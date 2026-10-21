import {describe,it,expect,vi,afterEach} from 'vitest';
import {refreshLoop} from './refresh';
afterEach(()=>vi.useRealTimers());
describe('refresh scheduling',()=>{
 it('does not overlap and stops on cleanup',async()=>{
  vi.useFakeTimers();
  let finish:()=>void=()=>{};
  const load=vi.fn(()=>new Promise<void>(resolve=>{finish=resolve;}));
  const loop=refreshLoop(load,()=>true,5000);
  const first=loop.run();await loop.run();await vi.advanceTimersByTimeAsync(15000);
  expect(load).toHaveBeenCalledTimes(1);
  finish();await first;loop.stop();await vi.advanceTimersByTimeAsync(15000);
  expect(load).toHaveBeenCalledTimes(1);
 });
 it('pauses while hidden and refreshes on wake',async()=>{
  vi.useFakeTimers();let visible=true;const load=vi.fn(async()=>{});
  const loop=refreshLoop(load,()=>visible,5000);
  await loop.run();visible=false;await vi.advanceTimersByTimeAsync(15000);
  expect(load).toHaveBeenCalledTimes(1);
  visible=true;await loop.run();expect(load).toHaveBeenCalledTimes(2);loop.stop();
 });
 it('manual inventories do not schedule background reads',async()=>{
  vi.useFakeTimers();const load=vi.fn(async()=>{});const loop=refreshLoop(load,()=>true,0);
  await loop.run();await vi.advanceTimersByTimeAsync(60000);expect(load).toHaveBeenCalledTimes(1);loop.stop();
 });
 it('keeps polling after a handled network error',async()=>{
  vi.useFakeTimers();const load=vi.fn(async()=>{try{throw Error('offline');}catch{}});
  const loop=refreshLoop(load,()=>true,5000);await loop.run();await vi.advanceTimersByTimeAsync(5000);
  expect(load).toHaveBeenCalledTimes(2);loop.stop();
 });
});
