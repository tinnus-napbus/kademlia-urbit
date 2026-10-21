import type {Settings} from './types';
export const help:Record<string,string> = {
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
export const durations=new Set(['request-timeout','refresh-interval','lease','refresh']);
export function normalize(value:Settings):Settings {
 const out:Settings={};
 for(const [key,item] of Object.entries(value)){
   if(key==='seeds'){
     if(!Array.isArray(item) || item.some(x=>!/^~[a-z-]+$/.test(x))) throw new Error('Bootstrap ships must be @p names, such as ~zod.');
     out[key]=[...new Set(item)]; continue;
   }
   if(typeof item!=='string') throw new Error('Invalid setting '+key);
   if(key==='verbosity'){if(!['off','info','debug'].includes(item))throw new Error('Invalid verbosity.');out[key]=item;continue;}
   if(durations.has(key)){
     if(!/^~(?:[dhms]\d+)+$/.test(item) || !/[1-9]/.test(item)) throw new Error(key+': use a positive Hoon duration, such as ~s30, ~m5 or ~h12.');
     out[key]=item;continue;
   }
   if(!/^\d+(?:\.\d{3})*$/.test(item) || BigInt(item.replaceAll('.',''))<=0n) throw new Error(key+': enter a positive integer.');
   out[key]=BigInt(item.replaceAll('.','')).toString().replace(/\B(?=(\d{3})+(?!\d))/g,'.');
 }
 return out;
}
export const label=(key:string)=>key.replaceAll('-',' ');
