import {describe,it,expect} from 'vitest';
import {durationInput,durationWire,displayValue,hoonDate} from './format';
import {editableSettings,normalize} from './settings';

describe('dashboard value formatting',()=>{
 it('renders durations without Hoon syntax',()=>{
   expect(durationInput('~d1.h2')).toBe('1d 2h');
   expect(durationInput('~d1.h2.m30.s5')).toBe('1d 2h 30m 5s');
   expect(durationInput('~d1.000')).toBe('1000d');
 });
 it('converts familiar durations into canonical wire units',()=>{
   expect(durationWire(' 1d 6h ')).toBe('~d1.h6');
   expect(durationWire('90s')).toBe('~m1.s30');
   expect(durationWire('2H 30M')).toBe('~h2.m30');
   expect(durationWire('~m5')).toBe('~m5');
 });
 it.each(['0s','5','1.5h','-1m','5m junk','5ms','Infinityh'])('rejects ambiguous durations %s',value=>{
   expect(()=>durationWire(value)).toThrow();
 });
 it('keeps the wire snapshot untouched for concurrency checks',()=>{
   const wire={'request-timeout':'~m5','max-replica-keys':'10.000',seeds:['~zod'],verbosity:'off'};
   const editable=editableSettings(wire);
   expect(editable).toEqual({'request-timeout':'5m','max-replica-keys':'10000',seeds:['~zod'],verbosity:'off'});
   expect(normalize(editable)).toEqual(wire);
   (editable.seeds as string[]).push('~nec');
   expect(wire.seeds).toEqual(['~zod']);
   expect(wire['request-timeout']).toBe('~m5');
 });
 it('renders large integers and request IDs without rounding',()=>{
   expect(displayValue('9.007.199.254.740.993','capacity','en-US')).toBe('9,007,199,254,740,993');
   expect(displayValue('0v10','operation','en-US')).toBe('32');
   expect(displayValue('0v10','content','en-US')).toBe('0v10');
   expect(displayValue('1.234','name','en-US')).toBe('1.234');
   expect(displayValue('~zod','peer','en-US')).toBe('~zod');
   expect(displayValue('~m5','name','en-US')).toBe('~m5');
   expect(displayValue('~m5','request-timeout','en-US')).toBe('5m');
 });
 it('accepts conventional grouped integer inputs',()=>{
   expect(normalize({replication:'1,024'})).toEqual({replication:'1.024'});
   expect(()=>normalize({replication:'1,02'})).toThrow();
 });
 it('parses UTC timestamps including hexadecimal fractions',()=>{
   expect(hoonDate('~2026.10.27..12.30.05..8000')?.toISOString()).toBe('2026-10-27T12:30:05.500Z');
   expect(hoonDate('~2026.1.2')?.toISOString()).toBe('2026-01-02T00:00:00.000Z');
   expect(hoonDate('~2026.10.27..12.30.05..ffff.ffff.ffff.ffff')?.getUTCMilliseconds()).toBe(999);
   expect(hoonDate('~24.1.2')?.getUTCFullYear()).toBe(24);
 });
 it.each(['~2026.2.30','~2026.13.1','~2026.1.1..24.00.00','~s30','~9999999999999.1.1'])('rejects invalid dates %s',value=>{
   expect(hoonDate(value)).toBeNull();
   expect(displayValue(value,'seen','en-US','UTC')).toBe(value);
 });
 it('includes the time zone in date displays',()=>{
   const output=displayValue('~2026.10.27..12.30.05','deadline','en-US','UTC');
   expect(output).toContain('Oct 27, 2026');
   expect(output).toContain('12:30:05');
   expect(output).toContain('UTC');
 });
});
