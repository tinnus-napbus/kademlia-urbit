export type SchemeAction='register'|'unregister'|'join'|'leave'|'set-seeds';
export function isLocalBootstrap(joined: boolean, defaultShips: unknown, ship: string): boolean {
  return joined && Array.isArray(defaultShips) && !!ship && defaultShips.includes('~'+ship.replace(/^~/,''));
}
export function schemeCommand(expected:string, scheme:string, action:SchemeAction, verifier='', seeds='') {
  const term=(value:string)=>{const text=value.trim().replace(/^%/,'');if(!/^[a-z][a-z0-9-]*$/.test(text)||text.length>64)throw new Error('Use a lowercase term, at most 64 characters.');return text;};
  return {expected,scheme:term(scheme),action,...(action==='register'?{verifier:term(verifier)}:{}),...(action==='set-seeds'?{seeds:[...new Set(seeds.split(/[\s,]+/).filter(Boolean))]}:{})};
}
