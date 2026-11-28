// Read-only, offline regression coverage for scheme-qualified inspection.
import assert from 'node:assert/strict';
import {resolve} from 'node:path';
import {chromium} from 'playwright';
const browser=await chromium.launch({headless:true,...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{})});
try{
 const page=await browser.newPage();
 const errors=[],requests=[];
 page.on('pageerror',error=>errors.push(error.message));
 await page.route('http://dashboard.test/**',async route=>{
  const path=new URL(route.request().url()).pathname;
  if(path.startsWith('/~/scry/')){
   requests.push(path);
   let value={items:[],next:null};
   if(path.includes('/schemes/'))value={items:[{scheme:'urbit',joined:true},{scheme:'groundwire',joined:true},{scheme:'example',joined:false}],next:null};
   else if(path.endsWith('/summary.json'))value={scheme:path.includes('/groundwire/')?'groundwire':'urbit',joined:true,'live-contacts':'3',active:'2'};
   else if(path.includes('/names/start/'))value={items:[],next:'0v1'};
   else if(path.includes('/names/0v1/'))value={items:[{scheme:'groundwire',namespace:'gemtext',name:'/index'}],next:null};
   else if(path.includes('/active/'))value={items:[{scheme:'urbit',id:'1'},{scheme:'groundwire',id:'2'}],next:null};
   return route.fulfill({json:value});
  }
  if(path==='/session.js'||path==='/desk.js')return route.fulfill({contentType:'text/javascript',body:'window.ship="zod";window.desk="kademlia";'});
  return route.fulfill({path:resolve('dist',path.replace(/^\/apps\/kademlia\//,'')||'index.html')});
 });
 await page.goto('http://dashboard.test/apps/kademlia/');
 await page.getByRole('heading',{name:'Routing — %urbit',exact:true}).waitFor();
 await page.getByLabel(/^Scheme/).selectOption('groundwire');
 await page.getByRole('heading',{name:'Routing — %groundwire',exact:true}).waitFor();
 const nav=name=>page.getByRole('navigation').getByRole('button',{name,exact:false}).click();
 await nav('Peers');
 await page.getByRole('heading',{name:'Peers — %groundwire',exact:true}).first().waitFor();
 await page.getByText('No entries on this page',{exact:true}).waitFor();
 assert.ok(requests.some(p=>p.includes('/scheme/groundwire/peers/')));
 await page.getByLabel(/^Scheme/).selectOption('example');
 await page.getByText('Client-only: no retained local routing table for %example.',{exact:true}).waitFor();
 await page.getByLabel(/^Scheme/).selectOption('groundwire');
 await nav('Local announcements');
 await page.getByLabel(/^View/).selectOption('names');
 await page.getByText('No entries on this page',{exact:true}).waitFor();
 await page.getByRole('button',{name:'Next',exact:true}).click();
 await page.getByText('/index',{exact:true}).waitFor();
 assert.ok(requests.some(p=>p.includes('/scheme/groundwire/names/0v1/')));
 await nav('Replicas');
 await page.getByText('No entries on this page',{exact:true}).waitFor();
 assert.ok(requests.some(p=>p.includes('/scheme/groundwire/replicas/')));
 await nav('Activity');
 await page.getByLabel(/^Filter scheme/).selectOption('groundwire');
 await page.getByRole('cell',{name:'groundwire',exact:true}).waitFor();
 assert.equal(await page.getByRole('cell',{name:'urbit',exact:true}).count(),0);
 await page.getByLabel(/^View/).selectOption('completed');
 await page.getByText(/Retained results from the Urbit explicit-ID API only/).waitFor();
 assert.equal(await page.getByLabel(/^Filter scheme/).count(),0);
 await page.getByLabel(/^View/).selectOption('delivery');
 await page.getByText(/Shared transport queues across all schemes/).waitFor();
 assert.deepEqual(errors,[]);
 console.log('Scheme inspection browser checks passed.');
}finally{await browser.close();}
