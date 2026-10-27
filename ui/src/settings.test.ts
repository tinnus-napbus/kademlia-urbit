import {describe,it,expect} from 'vitest';
import {normalize,resetSetting} from './settings';
describe('settings',()=>{
 it('never rounds large integers',()=>expect(normalize({'max-replica-keys':'9007199254740993'})).toEqual({'max-replica-keys':'9.007.199.254.740.993'}));
 it('deduplicates seeds',()=>expect(normalize({seeds:['~zod','~nec','~zod']})).toEqual({seeds:['~zod','~nec']}));
 it('validates durations and verbosity',()=>expect(normalize({'request-timeout':'~m5',verbosity:'debug'})).toEqual({'request-timeout':'~m5',verbosity:'debug'}));
 it.each(['0','-1','1.5','NaN','Infinity'])('rejects invalid integers %s',value=>expect(()=>normalize({replication:value})).toThrow());
 it.each(['~s0','30','~m-1',''])('rejects invalid durations %s',value=>expect(()=>normalize({'request-timeout':value})).toThrow());
 it('rejects malformed ships',()=>expect(()=>normalize({seeds:['zod']})).toThrow());
 it('does not mutate the snapshot',()=>{const value={replication:'20000'};normalize(value);expect(value.replication).toBe('20000');});
 it('resets one field without touching other draft edits or snapshots',()=>{
   const draft={replication:'40',lease:'2d'};
   const defaults={replication:'20',lease:'~d1'};
   expect(resetSetting(draft,defaults,'lease')).toEqual({replication:'40',lease:'1d'});
   expect(draft.lease).toBe('2d');expect(defaults.lease).toBe('~d1');
 });
 it('copies array defaults and rejects missing defaults',()=>{
   const defaults={seeds:[] as string[]};
   const draft=resetSetting({seeds:['~zod']},defaults,'seeds');
   expect(draft.seeds).toEqual([]);
   (draft.seeds as string[]).push('~nec');expect(defaults.seeds).toEqual([]);
   expect(()=>resetSetting({},defaults,'lease')).toThrow();
 });
});
