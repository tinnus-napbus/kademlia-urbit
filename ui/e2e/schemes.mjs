// Development-ship test: creates/updates the dedicated dashboard-test registry entry.
import assert from 'node:assert/strict';
import {resolve,sep} from 'node:path';
import {chromium} from 'playwright';
const {SHIP_URL,SHIP_CODE,ALLOW_CONFIG_CHANGES,UI_DIST}=process.env;
if(!SHIP_URL||!SHIP_CODE||ALLOW_CONFIG_CHANGES!=='yes')throw Error('Development ship credentials and ALLOW_CONFIG_CHANGES=yes required');
const browser=await chromium.launch({headless:true,...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{})});
const context=await browser.newContext({baseURL:SHIP_URL});
const errors=[];
try{
 assert.equal((await context.request.post('/~/login',{form:{password:SHIP_CODE}})).status(),200);
 if(UI_DIST){const root=resolve(UI_DIST);await context.route('**/apps/kademlia/**',route=>{
  const path=resolve(root,new URL(route.request().url()).pathname.slice('/apps/kademlia/'.length)||'index.html');
  assert.ok(path.startsWith(root+sep));return route.fulfill({path});
 });}
 const page=await context.newPage();page.on('pageerror',e=>errors.push(e.message));page.on('dialog',d=>d.accept());
 await page.goto('/apps/kademlia/');
 await page.getByRole('navigation').getByRole('button',{name:'Schemes'}).click();
 await page.getByText('Register a scheme',{exact:true}).click();
 const form=page.locator('form').filter({has:page.getByLabel('Scheme tag',{exact:true})});
 await form.getByLabel('Scheme tag',{exact:true}).fill('dashboard-test');
 await form.getByLabel('Verifier agent',{exact:true}).fill('scheme-test-observer');
 await form.getByRole('button',{name:'Register',exact:true}).click();
 const editor=page.locator('.scheme-editor');
 await editor.getByRole('heading',{name:'%dashboard-test',exact:true}).waitFor();
 for(const agent of ['kademlia','content-routing','content-discovery']){
  const budget=page.locator('article').filter({has:page.getByRole('heading',{name:`%${agent} record budget`,exact:true})});
  await budget.getByRole('button',{name:'Apply opt-in',exact:true}).click();
  await budget.getByRole('status').filter({hasText:'Applied.'}).waitFor();
  const response=await context.request.get(`/~/scry/${agent}/admin/v1/scheme/dashboard-test/budget.json`);
  assert.equal(response.status(),200);
  assert.equal((await response.json())['response-bytes'],'4.194.304');
  await budget.getByRole('button',{name:'Use ordinary limits',exact:true}).click();
  await page.waitForFunction(async({agent})=>{
   return await fetch(`/~/scry/${agent}/admin/v1/scheme/dashboard-test/budget.json`).then(r=>r.json())===null;
  },{agent});
 }
 if(await editor.getByRole('button',{name:'Leave scheme',exact:true}).count()){
  await editor.getByRole('button',{name:'Leave scheme',exact:true}).click();
 }
 await editor.getByRole('button',{name:'Join scheme',exact:true}).click();
 await editor.getByRole('button',{name:'Leave scheme',exact:true}).waitFor();
 await editor.getByLabel('Scheme bootstrap ships').fill('~wes\n~bud');
 await editor.getByRole('button',{name:'Apply bootstrap ships'}).click();
 await page.waitForFunction(async()=>{
  const data=await fetch('/~/scry/kademlia/admin/v1/schemes/start/50.json').then(r=>r.json());
  return data.items.some(x=>x.scheme==='dashboard-test'&&x.joined&&x.seeds.includes('~wes')&&x.seeds.includes('~bud'));
 });
 for(const agent of ['content-routing','content-discovery']){
  await page.getByRole('combobox',{name:'Scheme inspection',exact:true}).selectOption(agent);
  const response=await context.request.get(`/~/scry/${agent}/admin/v1/scheme/dashboard-test/replicas/start/50.json`);
  assert.equal(response.status(),200);assert.ok(Array.isArray((await response.json()).items));
 }
 await page.screenshot({path:'/tmp/kademlia-schemes.png',fullPage:true});
 await editor.getByRole('button',{name:'Leave scheme',exact:true}).click();
 await editor.getByRole('button',{name:'Join scheme',exact:true}).waitFor();
 await editor.getByRole('button',{name:'Unregister',exact:true}).click();
 await page.waitForFunction(async()=>{
  const data=await fetch('/~/scry/kademlia/admin/v1/schemes/start/50.json').then(r=>r.json());
  return data.items.some(x=>x.scheme==='dashboard-test'&&!x.joined&&x.verifier===null);
 });
 assert.deepEqual(errors,[]);console.log('Scheme dashboard live checks passed.');
}finally{await browser.close();}
