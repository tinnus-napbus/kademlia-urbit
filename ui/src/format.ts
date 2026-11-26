// The wire API keeps Hoon literals. Only the presentation boundary translates them.
const integerFields = new Set(['live-contacts','replacement-contacts','buckets','seeds','active',
 'pending','completed','bucket-capacity','replacement-capacity','alpha','feistel-rounds',
 'fails','depth','in-flight','candidates','contacts','queued-requests','queued-responses',
 'expired-total','overflow-dropped','origins','replica-keys','capacity','revision','apps',
 'records','remaining','replication','concurrency','global-concurrency','refresh-batch',
 'max-record-bytes','max-providers','max-records-per-key','max-records-per-publisher',
 'max-replica-keys','bytes','size','count','max-targets','max-waiters','max-bytes','targets','waiters','bootstrap-bytes','replacement-bytes','adapters','schemes','failed']);
const dateFields = new Set(['seen','refreshed','sent','deadline','wake','refresh-at','expires','lease-until','at']);
const requestFields = new Set(['id','request','operation','lookup','delivery']);
const durationFields = new Set(['request-timeout','refresh-interval','lease','refresh','timeout']);
const secondsPerUnit:Record<string,bigint> = {d:86400n,h:3600n,m:60n,s:1n};

export function durationInput(value:string):string {
 if(!/^~[dhms]\d+(?:\.\d{3})*(?:\.[dhms]\d+(?:\.\d{3})*)*$/.test(value)) return value;
 return [...value.matchAll(/([dhms])(\d+(?:\.\d{3})*)/g)]
   .map(([,unit,amount])=>amount.replaceAll('.','')+unit).join(' ');
}

export function durationWire(value:string):string {
 // Also accept existing literals for scripts and pasted configurations.
 const text=durationInput(value.trim()).toLowerCase();
 if(!/^(?:\d+\s*[dhms]\s*)+$/.test(text))
   throw new Error('Enter a duration such as 30s, 5m, 12h or 1d 6h.');
 let seconds=0n;
 for(const [,amount,unit] of text.matchAll(/(\d+)\s*([dhms])/g))
   seconds+=BigInt(amount)*secondsPerUnit[unit];
 if(seconds===0n)throw new Error('Duration must be greater than zero.');
 const result:string[]=[];
 for(const [unit,scale] of Object.entries(secondsPerUnit)){
   const amount=seconds/scale; seconds%=scale;
   if(amount)result.push(unit+amount);
 }
 return '~'+result.join('.');
}

export function integerInput(value:string):string {
 return /^\d+(?:\.\d{3})*$/.test(value)?value.replaceAll('.',''):value;
}

export function hoonDate(value:string):Date|null {
 const match=/^~(\d+)\.(\d{1,2})\.(\d{1,2})(?:\.\.(\d{1,2})\.(\d{1,2})\.(\d{1,2})(?:\.\.([0-9a-f]{4}(?:\.[0-9a-f]{4})*))?)?$/.exec(value);
 if(!match)return null;
 const [,y,mo,d,h='0',mi='0',s='0',fraction='']=match;
 const hex=fraction.replaceAll('.','');
 const ms=hex?Number(BigInt('0x'+hex)*1000n/(16n**BigInt(hex.length))):0;
 const date=new Date(0);
 date.setUTCFullYear(Number(y),Number(mo)-1,Number(d));
 date.setUTCHours(Number(h),Number(mi),Number(s),ms);
 if(!Number.isFinite(date.getTime()) || date.getUTCFullYear()!==Number(y) ||
    date.getUTCMonth()!==Number(mo)-1 || date.getUTCDate()!==Number(d) ||
    date.getUTCHours()!==Number(h) || date.getUTCMinutes()!==Number(mi) ||
    date.getUTCSeconds()!==Number(s))return null;
 return date;
}

export function displayValue(value:string|number, field='', locale?:string, timeZone?:string):string {
 const text=String(value);
 if(dateFields.has(field)){
   const date=hoonDate(text);
   if(date)return new Intl.DateTimeFormat(locale,{year:'numeric',month:'short',day:'numeric',
     hour:'2-digit',minute:'2-digit',second:'2-digit',timeZoneName:'short',timeZone}).format(date);
 }
 if(requestFields.has(field)&&/^0v[0-9a-v]+(?:\.[0-9a-v]+)*$/.test(text)){
   const number=[...text.slice(2).replaceAll('.','')].reduce((n,digit)=>n*32n+BigInt(parseInt(digit,32)),0n);
   return number.toLocaleString(locale);
 }
 if((integerFields.has(field)||field.endsWith('-bytes')||['byte-dropped','limit','jobs'].includes(field))&&/^\d+(?:\.\d{3})*$/.test(text))
   return BigInt(integerInput(text)).toLocaleString(locale);
 // Recognizable duration literals can appear inside nested settings summaries.
 return durationFields.has(field)?durationInput(text):text;
}
