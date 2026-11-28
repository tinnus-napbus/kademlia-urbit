// Opt-in live integration tests. Use a development ship: settings are changed
// temporarily and restored in finally. No agent is stopped or reset.
import assert from 'node:assert/strict';
import {resolve, sep} from 'node:path';
import {chromium} from 'playwright';

const origin=process.env.SHIP_URL;
const code=process.env.SHIP_CODE;
if(!origin || !code || process.env.ALLOW_CONFIG_CHANGES!=='yes')
  throw new Error('Set SHIP_URL, SHIP_CODE and ALLOW_CONFIG_CHANGES=yes for a development ship.');
const browser=await chromium.launch({headless:true,
  ...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{}),
});
const context=await browser.newContext({baseURL:origin});
// Optionally test the candidate bundle without replacing the deployed glob.
// All authentication, JSON conversions, pokes and scries still hit the ship.
if(process.env.UI_DIST){
  const root=resolve(process.env.UI_DIST);
  await context.route('**/apps/kademlia/**',route=>{
    const relative=new URL(route.request().url()).pathname.slice('/apps/kademlia/'.length)||'index.html';
    const path=resolve(root,relative);
    assert.ok(path.startsWith(root+sep),'asset path outside UI_DIST');
    return route.fulfill({path});
  });
}
const agents=['kademlia','content-routing','content-discovery'];
const originals=new Map();
const errors=[];
context.on('page',page=>page.on('pageerror',error=>errors.push(error.message)));
async function settings(agent){
  const response=await context.request.get(`/~/scry/${agent}/admin/v1/settings.json`);
  assert.equal(response.status(),200,`${agent} settings HTTP status`);
  return response.json();
}
async function open(){
  const page=await context.newPage();
  await page.goto('/apps/kademlia/');
  await page.getByRole('navigation').getByRole('button',{name:'Settings'}).click();
  for(const agent of agents) await panel(page,agent).locator('form').waitFor();
  return page;
}
function panel(page,agent){return page.locator('article').filter({has:page.locator('code').filter({hasText:new RegExp(`^%${agent}$`)})});}
function inputValue(value){
  if(Array.isArray(value))return value.join('\n');
  if(/^~[dhms]\d+(?:\.\d{3})*(?:\.[dhms]\d+(?:\.\d{3})*)*$/.test(value))
    return [...value.matchAll(/([dhms])(\d+(?:\.\d{3})*)/g)].map(([,u,n])=>n.replaceAll('.','')+u).join(' ');
  return /^\d+(?:\.\d{3})*$/.test(value)?value.replaceAll('.',''):value;
}
async function fill(page,agent,values){
  for(const [key,value] of Object.entries(values)){
    if(key==='seeds')continue;
    const input=panel(page,agent).getByLabel(key.replaceAll('-',' '),{exact:true});
    if(key==='verbosity')await input.selectOption(value);
    else await input.fill(inputValue(value));
  }
}
async function submit(page,agent,success=true){
  const box=panel(page,agent);
  await box.getByRole('button',{name:'Apply settings'}).click();
  const result=box.locator('.actions [role="status"]');
  await result.filter({hasText:/Applied\.|Not applied:/}).waitFor();
  assert.match(await result.innerText(),success?/^Applied\./:/^Not applied:/);
}
function alternative(original){
  return Object.fromEntries(Object.entries(original).map(([key,value])=>{
    if(key==='seeds')return [key,value];
    if(key==='verbosity')return [key,value==='off'?'info':'off'];
    if(key==='lease')return [key,value==='~d2'?'~d3':'~d2'];
    if(value.startsWith('~'))return [key,value==='~h2'?'~h3':'~h2'];
    if(['max-record-bytes','max-providers','max-records-per-key','max-records-per-publisher'].includes(key))
      return [key,BigInt(value.replaceAll('.',''))>1n?(BigInt(value.replaceAll('.',''))-1n).toString().replace(/\B(?=(\d{3})+(?!\d))/g,'.'):'2'];
    return [key,(BigInt(value.replaceAll('.',''))+1n).toString().replace(/\B(?=(\d{3})+(?!\d))/g,'.')];
  }));
}
try{
  const login=await context.request.post('/~/login',{form:{password:code}});
  assert.equal(login.status(),200,'login');
  for(const agent of agents)originals.set(agent,await settings(agent));
  const page=await open();
  for(const agent of agents){
    const next=alternative(originals.get(agent));
    await fill(page,agent,next);
    await submit(page,agent);
    assert.deepEqual(await settings(agent),next,`${agent}: all fields read back`);
    await page.reload();
    await page.getByRole('navigation').getByRole('button',{name:'Settings'}).click();
    await panel(page,agent).locator('form').waitFor();
    for(const [key,value] of Object.entries(next)){
      if(key==='seeds')continue;
      const input=panel(page,agent).getByLabel(key.replaceAll('-',' '),{exact:true});
      assert.equal(await input.inputValue(),inputValue(value),`${agent}: ${key} survives reload`);
    }
    console.log(`PASS ${agent}: save every setting and read back`);
  }
  // Valid frontend inputs, but an invalid relationship rejected by the agent.
  for(const agent of ['content-routing','content-discovery']){
    const invalid=await open();
    const before=await settings(agent);
    await fill(invalid,agent,{...before,refresh:before.lease});
    await submit(invalid,agent,false);
    assert.deepEqual(await settings(agent),before,'rejected configuration is atomic');
    await invalid.close();
    console.log(`PASS ${agent}: invalid configuration rejected atomically`);
  }
  // Both tabs read the same snapshot. The second must not overwrite the first.
  for(const agent of agents){
    const first=await open(), second=await open();
    const before=await settings(agent);
    const next={...before,verbosity:before.verbosity==='off'?'info':'off'};
    await fill(first,agent,next); await submit(first,agent);
    await fill(second,agent,{...before,verbosity:'debug'});
    await submit(second,agent,false);
    assert.deepEqual(await settings(agent),next,'stale snapshot must not overwrite');
    await first.close();await second.close();
    console.log(`PASS ${agent}: concurrent edit rejected`);
  }
  // Simulate the HTTP boundary of an unavailable agent without disrupting it.
  for(const agent of agents){
    const unavailable=await context.newPage();
    const pattern=`**/~/scry/${agent}/admin/v1/**`;
    await unavailable.route(pattern,route=>route.fulfill({status:404,body:'agent unavailable'}));
    await unavailable.goto('/apps/kademlia/');
    await panel(unavailable,agent).getByText(/Unavailable:/).waitFor();
    await unavailable.getByRole('navigation').getByRole('button',{name:'Settings'}).click();
    await panel(unavailable,agent).getByText(/Unavailable:/).waitFor();
    assert.equal(await panel(unavailable,agent).locator('form').count(),0);
    await unavailable.unroute(pattern);
    await panel(unavailable,agent).getByRole('button',{name:'Refresh',exact:true}).click();
    await panel(unavailable,agent).locator('form').waitFor();
    await unavailable.close();
    console.log(`PASS ${agent}: unavailable and recovered`);
  }
  assert.deepEqual(errors,[],'uncaught browser errors');
}finally{
  // A new snapshot prevents restoration from accidentally using stale state.
  const failures=[];
  try{
    for(const [agent,original] of originals){
      try{
        const page=await open();
        await fill(page,agent,original);await submit(page,agent);
        assert.deepEqual(await settings(agent),original,`${agent}: restored`);
        await page.close();
        console.log(`RESTORED ${agent}`);
      }catch(error){failures.push(new Error(`RESTORATION FAILED: ${agent}`,{cause:error}));}
    }
  }finally{await browser.close();}
  if(failures.length)throw new AggregateError(failures,'Could not restore all original settings');
}
assert.deepEqual(errors,[],'uncaught errors during cleanup');
