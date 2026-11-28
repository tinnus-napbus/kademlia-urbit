import {describe,it,expect} from 'vitest';
import {sharedSummary,inventoryPath,activityScope} from './scope';

describe('inspection scope',()=>{
 it('does not mislabel Urbit routing counters as shared totals',()=>{
  expect(sharedSummary('kademlia',{'live-contacts':'2',seeds:['~bud'],active:'4'})).toEqual({active:'4'});
 });
 it('keeps all-scheme origin counts and excludes legacy-only inventories',()=>{
  expect(sharedSummary('content-routing',{origins:'1',completed:'2','all-origin-records':'3','metadata-tasks':'4'})).toEqual({'all-origin-records':'3','metadata-tasks':'4'});
 });
 it('qualifies inventory requests, including Urbit',()=>{
  expect(inventoryPath('urbit','names')).toBe('scheme/urbit/names');
  expect(inventoryPath('groundwire','replicas')).toBe('scheme/groundwire/replicas');
 });
 it('explains limitations without inventing a completed-result scheme',()=>{
  expect(activityScope('kademlia','completed')).toContain('not retained');
  expect(activityScope('content-routing','completed')).toContain('Urbit explicit-ID');
  expect(activityScope('content-discovery','delivery')).toContain('across all schemes');
  expect(activityScope('kademlia','active')).toContain('bounded page');
 });
});
