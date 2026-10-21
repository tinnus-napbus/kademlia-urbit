export const agents = ['kademlia', 'content-routing', 'content-discovery'] as const;
export type Agent = typeof agents[number];
export type Json = null | boolean | string | number | Json[] | {[key:string]:Json};
export type Row = {[key:string]:Json};
export type Page = {items:Row[]; next:string|null; consistency?:string; active?:Json};
export type Settings = Record<string,string|string[]>;
declare global { interface Window {ship?:string; desk?:string;} }
