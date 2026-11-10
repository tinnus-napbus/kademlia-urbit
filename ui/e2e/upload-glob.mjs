// Upload the built frontend to a development ship's existing Kademlia docket.
import {resolve} from 'node:path';
import {chromium} from 'playwright';
const {SHIP_URL,SHIP_CODE,ALLOW_CONFIG_CHANGES}=process.env;
if(!SHIP_URL||!SHIP_CODE||ALLOW_CONFIG_CHANGES!=='yes')throw Error('Development ship credentials and ALLOW_CONFIG_CHANGES=yes required');
const browser=await chromium.launch({headless:true,...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{})});
try{
 const context=await browser.newContext({baseURL:SHIP_URL});
 const login=await context.request.post('/~/login',{form:{password:SHIP_CODE}});
 if(login.status()!==200)throw Error('Login failed');
 const page=await context.newPage();
 await page.goto('/docket/upload');
 await page.locator('select[name=desk]').selectOption('kademlia');
 await page.locator('input[type=file]').setInputFiles(resolve('dist'));
 await page.getByRole('button',{name:'glob!'}).click();
 await page.getByText('successfully globbed',{exact:true}).waitFor();
 console.log('Kademlia glob uploaded. Sync the updated desk.docket-0 from the ship.');
}finally{await browser.close();}
