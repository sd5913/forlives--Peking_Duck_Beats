import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import {fingerCount} from './gesture-math.mjs';

function pose(count) {
  const p=Array.from({length:21},()=>({x:.5,y:.6}));
  p[0]={x:.5,y:.85};p[9]={x:.5,y:.55};
  for (const [i,[tip,pip,mcp]] of [[8,6,5],[12,10,9],[16,14,13],[20,18,17]].entries()) {
    const x=.35+i*.1;
    p[mcp]={x,y:.55};p[pip]={x,y:.42};p[tip]={x,y:i<Math.min(count,4)?.22:.65};
  }
  p[3]={x:.35,y:.65};p[4]={x:count===5?.08:.42,y:.58};
  return p;
}
test('finger geometry preserves the six desktop gestures and rotation',()=>{
  for(let n=0;n<=5;n++){
    const p=pose(n);
    assert.equal(fingerCount(p),n);
    assert.equal(fingerCount(p.map(({x,y})=>({x:1-x,y}))),n);
    assert.equal(fingerCount(p.map(({x,y})=>({x:y,y:1-x}))),n);
  }
  assert.equal(fingerCount([]),-1);
});

function harness(getUserMedia){
  let stopped=0,terminated=0;
  const video={readyState:2,currentTime:1,style:{},setAttribute(){},async play(){},remove(){}};
  const document={baseURI:'https://example.org/game/',readyState:'loading',hidden:false,
    createElement:tag=>tag==='canvas'?{width:0,height:0,getContext:()=>({setTransform(){},drawImage(){}})}:video,
    body:{append(){}},addEventListener(){}};
  const context={window:{isSecureContext:true,addEventListener(){}},document,navigator:{mediaDevices:{getUserMedia}},
    URL,console:{warn(){}},requestAnimationFrame:()=>1,cancelAnimationFrame(){},performance:{now:()=>10},
    Worker:class{constructor(url){this.url=String(url);context.worker=this;}postMessage(){}terminate(){terminated++;}}};
  vm.runInNewContext(fs.readFileSync(new URL('camera.js',import.meta.url),'utf8'),context);
  const stream={getTracks:()=>[{stop(){stopped++;}}],getVideoTracks:()=>[{}]};
  return {api:context.window.MKCamera,context,stream,get stopped(){return stopped;},get terminated(){return terminated;}};
}
test('permission refusal is reported and can be retried',async()=>{
  let calls=0;
  const h=harness(async()=>{calls++;throw {name:'NotAllowedError'};});
  await h.api.start();
  const packets=JSON.parse(h.api.drain());
  assert.match(packets.at(-1).message,/permission denied/);
  assert.equal(packets.at(-1).running,false);
  await h.api.start();assert.equal(calls,2);
});
test('stop releases lens, worker and queued landmarks',async()=>{
  let h;h=harness(async()=>h.stream);
  await h.api.start();
  h.context.worker.onmessage({data:{type:'ready'}});
  h.context.worker.onmessage({data:{type:'sample',number:2,hand:[],side:'Right'}});
  h.api.stop();
  assert.equal(h.stopped,1);assert.equal(h.terminated,1);
  const packets=JSON.parse(h.api.drain());
  assert.equal(packets.length,1);assert.equal(packets[0].running,false);
});
test('stopping while permission is pending does not leak acquired camera',async()=>{
  let resolve;
  const h=harness(()=>new Promise(r=>resolve=r));
  const started=h.api.start();h.api.stop();resolve(h.stream);await started;
  assert.equal(h.stopped,1);assert.equal(h.context.worker,undefined);
});

test('worker URL carries the adapter revision so old one-hand workers cannot be reused',async()=>{
  let h;h=harness(async()=>h.stream);
  await h.api.start();
  const url=new URL(h.context.worker.url);
  assert.equal(url.pathname,'/game/camera-worker.mjs');
  assert.equal(url.searchParams.get('rev'),'__MK_BUILD_REVISION__');
  h.api.stop();
});
