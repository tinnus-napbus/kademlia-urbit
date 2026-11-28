import type {Agent, Row} from './types';

// Legacy summaries mix Urbit-only inventories with shared service counters.
export function sharedSummary(agent:Agent,row:Row):Row {
  const omitted=agent==='kademlia'
    ? ['live-contacts','replacement-contacts','buckets','seeds']
    : ['origins','completed','refresh-at','scheme-replica-keys','scheme-active','scheme-pending'];
  return Object.fromEntries(Object.entries(row).filter(([key])=>!omitted.includes(key)));
}

export function inventoryPath(scheme:string,collection:string):string {
  return 'scheme/'+encodeURIComponent(scheme)+'/'+collection;
}

export function activityScope(agent:Agent,collection:string):string {
  if(collection==='delivery')return 'Shared transport queues across all schemes; queues are grouped by peer, not scheme.';
  if(collection==='completed')return agent==='kademlia'
    ? 'Retained explicit-ID lookups across schemes. Their scheme is not retained after completion, so this view cannot be filtered by scheme.'
    : 'Retained results from the Urbit explicit-ID API only. Groundwire and generic scheme operations return callbacks and are not retained here.';
  return 'Operations across schemes. A scheme filter applies to each bounded page; an empty page may still have a next page.';
}
