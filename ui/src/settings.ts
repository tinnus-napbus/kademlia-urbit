import type {Settings} from './types';
import {durationInput, durationWire, integerInput} from './format';
export const help:Record<string,string> = {
 'response-peer-bytes':'Queued and active response payload budget per peer, in bytes. Requests are exempt; active pokes remain charged until acknowledged or breached.',
 'response-total-bytes':'Total queued and active response payload budget for this agent, in bytes.',
 'pending-bytes':'Unverified incoming and local publication data retained by this agent, in bytes.',
 'lookup-bytes':'Authenticated records retained by one lookup, in bytes. Capacity completes with a truncated result.',
 'results-bytes':'Authenticated lookup records retained across this agent, in bytes. Identical large atoms share accounting.',
 'replica-bytes':'Replica data budget in bytes. Expired records are pruned first; lowering this does not purge live records.',
 'verification-bytes':'Shared custom-verifier evidence budget in bytes. Identical large atoms share accounting.',
 'max-targets':'Maximum distinct targets admitted to this adapter. Lowering does not discard existing work.',
 'max-waiters':'Maximum callers sharing queued and active introductions.',
 'max-bytes':'Maximum retained evidence bytes, including replacement bundles.',
 timeout:'Maximum wait for newly admitted callers. Does not cancel the underlying gw-btc import.',
 'request-timeout':'Logical request and queued-delivery deadline.',
 'refresh-interval':'How often stale routing buckets become eligible for refresh.',
 replication:'Desired number of record holders, including this ship.',
 concurrency:'Maximum simultaneous requests per operation.',
 'global-concurrency':'Maximum simultaneous requests across operations.',
 lease:'Maximum local lease granted to a replica record.',
 refresh:'Interval between local-origin refreshes.',
 'refresh-batch':'Maximum origins processed in a refresh batch.',
 'max-record-bytes':'Maximum encoded size of an individual record.',
 'max-providers':'Maximum provider records retained per content key.',
 'max-records-per-key':'Maximum discovery records retained per topic key.',
 'max-records-per-publisher':'Maximum discovery records from one publisher per key.',
 'max-replica-keys':'Replica-key capacity. Lowering this is not an immediate purge.',
 verbosity:'Agent application logging; independent of the generic verb wrapper.'
};
export const durations=new Set(['request-timeout','refresh-interval','lease','refresh','timeout']);
export function editableSettings(value:Settings):Settings {
 return Object.fromEntries(Object.entries(value).map(([key,item])=>[key,
   typeof item!=='string'? [...item]:durations.has(key)?durationInput(item):integerInput(item)]));
}
export function resetSetting(current:Settings,defaults:Settings,key:string):Settings {
 if(!Object.hasOwn(defaults,key))throw new Error('No default available for '+key);
 return {...current,[key]:editableSettings({[key]:defaults[key]})[key]};
}
export function normalize(value:Settings):Settings {
 const out:Settings={};
 for(const [key,item] of Object.entries(value)){
   if(key==='seeds'){
     if(!Array.isArray(item) || item.some(x=>!/^~[a-z-]+$/.test(x))) throw new Error('Enter ship names such as ~zod.');
     out[key]=[...new Set(item)]; continue;
   }
   if(typeof item!=='string') throw new Error('Invalid setting '+key);
   if(key==='verbosity'){if(!['off','info','debug'].includes(item))throw new Error('Invalid verbosity.');out[key]=item;continue;}
   if(durations.has(key)){
     try {out[key]=durationWire(item);} catch(error){throw new Error(label(key)+': '+(error as Error).message);}
     continue;
   }
   const number=item.trim();
   if(!/^(?:\d+|\d{1,3}(?:,\d{3})+|\d+(?:\.\d{3})+)$/.test(number) || BigInt(number.replace(/[.,]/g,''))<=0n) throw new Error(label(key)+': enter a positive whole number.');
   out[key]=BigInt(number.replace(/[.,]/g,'')).toString().replace(/\B(?=(\d{3})+(?!\d))/g,'.');
 }
 return out;
}
export const label=(key:string)=>key.replaceAll('-',' ');
