// Offline browser smoke test. Hoon tests exercise authorization and configuration
// pokes; this checks rendering and edits without requiring a running adapter.
import assert from 'node:assert/strict';
import {resolve} from 'node:path';
import {chromium} from 'playwright';

const browser=await chromium.launch({headless:true,
  ...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{}),
});
try {
  const page=await browser.newPage();
  const errors=[];
  page.on('pageerror',error=>errors.push(error.message));
  const config={'max-targets':'32','max-waiters':'256','max-bytes':'67108864',timeout:'~m5'};
  await page.route('http://dashboard.test/**',async route=>{
    const path=new URL(route.request().url()).pathname;
    if(path.startsWith('/~/scry/')) {
      if(path.includes('/missing-adapter/'))return route.fulfill({status:404});
      const value=path.endsWith('/settings.json')||path.endsWith('/defaults.json')?config
        :path.endsWith('/introductions/summary.json')?{revision:'1',adapters:'1',schemes:'1',pending:'0'}
        :path.endsWith('/summary.json')?{connected:true,targets:'0',waiters:'0',bytes:'0'}
        :{items:[],next:null};
      return route.fulfill({json:value});
    }
    if(path==='/session.js'||path==='/desk.js')return route.fulfill({contentType:'text/javascript',body:'window.ship="zod";window.desk="kademlia";'});
    return route.fulfill({path:resolve('dist',path.replace(/^\/apps\/kademlia\//,'')||'index.html')});
  });
  await page.goto('http://dashboard.test/apps/kademlia/');
  await page.getByRole('navigation').getByRole('button',{name:/Introductions/}).click();
  await page.getByRole('heading',{name:'Introduction policy',exact:true}).waitFor();
  const targets=page.getByLabel('max targets',{exact:true});
  await targets.waitFor();
  await targets.fill('64');
  await page.getByRole('button',{name:'Reset max targets to default',exact:true}).click();
  assert.equal(await targets.inputValue(),'32');
  await page.locator('.introduction-editor select').selectOption('seed');
  await page.locator('.introduction-editor textarea').waitFor();
  await page.getByLabel('Inspect adapter agent',{exact:true}).fill('missing-adapter');
  await page.getByLabel('Inspect adapter agent',{exact:true}).press('Enter');
  await page.getByText('Unavailable: Agent or admin interface unavailable.',{exact:true}).first().waitFor();
  assert.deepEqual(errors,[]);
  console.log('Introduction dashboard smoke test passed.');
} finally {
  await browser.close();
}
