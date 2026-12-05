import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {Recognizer,extract,ACTIONS} from './recognizer.mjs';
const fixtures=JSON.parse(readFileSync(new URL('./parity-fixtures.json',import.meta.url)));
for(const [i,sequence] of fixtures.sequences.entries())test(`Python parity trajectory ${i+1}`,()=>{
 const r=new Recognizer();for(const row of sequence){if(row.select){r.select(row.select);continue;}
 const e=r.update(row.hands,row.now);assert.deepEqual(e,row.event);assert.equal(r.status,row.status);assert.ok(Math.abs(r.progress-row.progress)<1e-10);}
});
test('invalid landmarks cannot become a hand',()=>{assert.equal(extract([],'Left'),null);assert.equal(extract(Array.from({length:21},()=>[0,0,0]),'Left'),null);});
test('all six plan actions are exposed',()=>assert.deepEqual(ACTIONS,['turn','lift','chop','place','spread','roll']));
