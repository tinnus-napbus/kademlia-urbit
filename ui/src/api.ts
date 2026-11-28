import Urbit from '@urbit/http-api';
import {agents, type Agent, type Settings, type Json, type Row, type Page} from './types';
const client = new Urbit('', '', 'kademlia');
// http-api registers this method unbound, so navigation calls it with window
// as its receiver. Preserve the client receiver when deleting the channel.
window.removeEventListener('beforeunload', client.delete);
window.addEventListener('beforeunload', () => { void client.delete().catch(() => {}); });
client.ship = window.ship || '';
client.verbose = import.meta.env.DEV;
export async function inspect<T>(app:string, path:string):Promise<T> {
  const response=await fetch('/~/scry/'+encodeURIComponent(app)+'/admin/v1/'+path+'.json', {credentials:'same-origin',signal:AbortSignal.timeout(15000)});
  if(!response.ok) throw new Error(response.status===401?'Sign in to this ship through Landscape.':response.status===404?'Agent or admin interface unavailable.':'Inspection failed (HTTP '+response.status+').');
  return response.json() as Promise<T>;
}
export async function configure(app:string, expected:Settings, value:Settings) {
  await client.poke({app, mark:agents.includes(app as Agent)?app+'-admin-1':'groundwire-introduction-admin-1', json:{expected,value}});
}
export async function schemeRows():Promise<Row[]> {
  const rows:Row[]=[];
  const visited=new Set<string>();
  let cursor:string|null='start';
  while(cursor) {
    if(visited.has(cursor))throw new Error('Scheme registry changed while reading. Refresh to retry.');
    visited.add(cursor);
    const page:Page=await inspect<Page>('kademlia','schemes/'+encodeURIComponent(cursor)+'/100');
    rows.push(...page.items);
    cursor=page.next;
  }
  return rows;
}
export async function configureIntroduction(command:Record<string,Json>) {
  await client.poke({app:'kademlia',mark:'peer-introduction-admin-1',json:command});
}
export async function configureScheme(command:Record<string,Json>) {
  await client.poke({app:'kademlia', mark:'scheme-admin-1', json:command});
}
export async function configureRecordBudget(app:Agent,scheme:string,value:Settings|null) {
  await client.poke({app,mark:'scheme-record-budget-1',json:{scheme,value}});
}
export function errorText(error:unknown):string {
  if (error instanceof Error) return error.message;
  if (typeof error === 'string') return error;
  if (error) return JSON.stringify(error);
  return 'Request rejected or connection unavailable.';
}
