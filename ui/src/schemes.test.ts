import {describe,it,expect} from 'vitest';
import {schemeCommand,isLocalBootstrap} from './schemes';
describe('local bootstrap role',()=>{
 it('shows the joined default peer with either ship spelling',()=>{
  expect(isLocalBootstrap(true,['~bud'],'bud')).toBe(true);
  expect(isLocalBootstrap(true,['~bud','~dev'],'dev')).toBe(true);
  expect(isLocalBootstrap(true,['~bud','~dev'],'nec')).toBe(false);
  expect(isLocalBootstrap(false,['~bud','~dev'],'dev')).toBe(false);
  expect(isLocalBootstrap(true,['~bud'],'~bud')).toBe(true);
 });
 it('does not claim a role for other ships, missing metadata, or a left overlay',()=>{
  expect(isLocalBootstrap(true,['~bud'],'dev')).toBe(false);
  expect(isLocalBootstrap(false,['~bud'],'bud')).toBe(false);
  expect(isLocalBootstrap(true,null,'bud')).toBe(false);
  expect(isLocalBootstrap(true,['~bud'],'')).toBe(false);
  expect(isLocalBootstrap(true,[],'bud')).toBe(false);
  expect(isLocalBootstrap(true,'~bud','bud')).toBe(false);
 });
});
describe('scheme commands',()=>{
 it('keeps revision strings and strips optional sigils',()=>expect(schemeCommand('1.000','%test','register','%verifier')).toEqual({expected:'1.000',scheme:'test',action:'register',verifier:'verifier'}));
 it('normalizes bootstrap ships without changing ship identities',()=>expect(schemeCommand('2','test','set-seeds','','~bud, ~wes\n~bud').seeds).toEqual(['~bud','~wes']));
 it('rejects path and case injection',()=>{expect(()=>schemeCommand('1','test/other','join')).toThrow();expect(()=>schemeCommand('1','Test','join')).toThrow();});
 it('allows clearing bootstrap ships',()=>expect(schemeCommand('2','test','set-seeds').seeds).toEqual([]));
});
