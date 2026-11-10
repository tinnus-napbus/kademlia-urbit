import {describe,it,expect} from 'vitest';
import {schemeCommand} from './schemes';
describe('scheme commands',()=>{
 it('keeps revision strings and strips optional sigils',()=>expect(schemeCommand('1.000','%test','register','%verifier')).toEqual({expected:'1.000',scheme:'test',action:'register',verifier:'verifier'}));
 it('normalizes bootstrap ships without changing ship identities',()=>expect(schemeCommand('2','test','set-seeds','','~bud, ~wes\n~bud').seeds).toEqual(['~bud','~wes']));
 it('rejects path and case injection',()=>{expect(()=>schemeCommand('1','test/other','join')).toThrow();expect(()=>schemeCommand('1','Test','join')).toThrow();});
 it('allows clearing bootstrap ships',()=>expect(schemeCommand('2','test','set-seeds').seeds).toEqual([]));
});
