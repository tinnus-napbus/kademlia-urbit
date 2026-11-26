import {describe,it,expect} from 'vitest';
import {introductionCommand,introductionTerm} from './introductions';
describe('introduction controls',()=>{
 it('uses policy revision and supports removal',()=>{
  expect(introductionCommand('7','adapter',{protocol:'%groundwire-1',agent:'renamed'})).toEqual({expected:'7',action:'adapter',protocol:'groundwire-1',agent:'renamed'});
  expect(introductionCommand('7','adapter',{protocol:'groundwire-1'},true).agent).toBeNull();
 });
 it('deduplicates and clears requirements',()=>{
  expect(introductionCommand('1','require',{scheme:'groundwire',protocols:'groundwire-1, groundwire-1'}).protocols).toEqual(['groundwire-1']);
  expect(introductionCommand('1','require',{scheme:'groundwire',protocols:''}).protocols).toEqual([]);
 });
 it('accepts multiple encoded proofs but never converts them to numbers',()=>{
  const fields={scheme:'groundwire',ship:'~wet',evidence:'{"groundwire-1":"0wabc.DEF~9","example-1":"0w0"}'};
  expect(introductionCommand('2','seed',fields).evidence).toEqual(JSON.parse(fields.evidence));
  expect(introductionCommand('2','seed',fields,true).evidence).toBeNull();
 });
 it('rejects malformed identities and payload shapes',()=>{
  expect(()=>introductionTerm('../base')).toThrow();
  for(const evidence of ['[]','null','{"bad/key":"0w1"}','{"groundwire-1":42}','{"groundwire-1":"0v1"}'])
   expect(()=>introductionCommand('1','seed',{scheme:'groundwire',ship:'~wet',evidence})).toThrow();
 });
});
