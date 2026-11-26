import type {Json} from './types';
export function introductionTerm(value:string):string {
 const term=value.trim().replace(/^%/,'');
 if(!/^[a-z][a-z0-9-]{0,63}$/.test(term))throw new Error('Use a lowercase term, at most 64 characters.');
 return term;
}
export function introductionCommand(expected:string,action:string,fields:Record<string,string>,remove=false):Record<string,Json> {
 const base={expected,action};
 if(action==='adapter')return {...base,protocol:introductionTerm(fields.protocol),agent:remove?null:introductionTerm(fields.agent)};
 if(action==='require')return {...base,scheme:introductionTerm(fields.scheme),protocols:[...new Set(fields.protocols.split(/[\s,]+/).filter(Boolean).map(introductionTerm))]};
 if(action!=='seed')throw new Error('Unknown introduction command.');
 const ship=fields.ship.trim();
 if(!/^~[a-z-]+$/.test(ship))throw new Error('Enter a ship name beginning with ~.');
 let evidence:Record<string,string>|null=null;
 if(!remove){
  if(fields.evidence.length>24_000_000)throw new Error('Evidence is too large.');
  const parsed:unknown=JSON.parse(fields.evidence);
  if(!parsed||Array.isArray(parsed)||typeof parsed!=='object')throw new Error('Evidence must be an object mapping protocols to @uw bundles.');
  evidence={};
  for(const [key,value] of Object.entries(parsed)){
   if(introductionTerm(key)!==key||typeof value!=='string'||!/^0w[0-9a-zA-Z.~+-]+$/.test(value))throw new Error('Each protocol must map to an @uw-encoded bundle.');
   evidence[key]=value;
  }
  if(Object.keys(evidence).length>20)throw new Error('At most 20 evidence protocols per ship.');
 }
 return {...base,scheme:introductionTerm(fields.scheme),ship,evidence};
}
