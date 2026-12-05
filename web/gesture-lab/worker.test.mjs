import test from 'node:test';import assert from 'node:assert/strict';import vm from 'node:vm';import {readFileSync} from 'node:fs';
test('camera worker initializes two-hand model and forwards raw current landmarks',async()=>{
 let options,closed=0;const messages=[],points=Array.from({length:21},()=>({x:.2,y:.3,z:0}));
 const self={exports:{FilesetResolver:{forVisionTasks:async()=>({})},HandLandmarker:{createFromOptions:async(_,opts)=>{options=opts;return {detectForVideo:()=>({landmarks:[points,points],handedness:[[{categoryName:'Left'}],[{categoryName:'Right'}]]})};}}},location:{href:'https://example.test/gesture-lab/worker.js'}};
 const context={self,importScripts(){},postMessage:d=>messages.push(d),URL};vm.runInNewContext(readFileSync(new URL('./worker.js',import.meta.url),'utf8'),context);
 // The browser bundle populates self.exports during importScripts.
 const bundle=context.self.exports; context.importScripts=()=>Object.assign(self.exports,bundle);
 // The script clears exports before import; restore the controlled bundle now.
 Object.assign(self.exports,{FilesetResolver:{forVisionTasks:async()=>({})},HandLandmarker:{createFromOptions:async(_,opts)=>{options=opts;return {detectForVideo:()=>({landmarks:[points,points],handedness:[[{categoryName:'Left'}],[{categoryName:'Right'}]]})};}}});
 await self.onmessage({data:{type:'init'}});assert.equal(messages[0].type,'ready');assert.equal(options.numHands,2);assert.equal(options.minHandDetectionConfidence,.65);
 await self.onmessage({data:{type:'frame',frame:{close(){closed++;}},time:100,width:640,height:480}});assert.equal(messages[1].hands.length,2);assert.equal(messages[1].time,100);assert.equal(closed,1);
});
