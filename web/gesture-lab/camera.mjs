export class Camera{
 constructor({onSample,onState,onError,canvas,env=globalThis}){Object.assign(this,{onSample,onState,onError,canvas,env,token:0,active:false,stream:null,video:null,worker:null,raf:0,timer:0});}
 release(){this.active=false;this.env.cancelAnimationFrame(this.raf);this.env.clearTimeout(this.timer);this.worker?.terminate();this.worker=null;this.stream?.getTracks().forEach(t=>t.stop());this.stream=null;this.video?.pause();this.video?.remove();this.video=null;this.onState('off');}
 stop(){this.token++;this.release();}
 async start(){
  if(this.active)return;const token=++this.token;this.active=true;this.onState('starting');
  const fail=e=>{if(token!==this.token)return;this.token++;this.release();this.onError(e);};
  try{
   const env=this.env;if(!env.isSecureContext||!env.navigator.mediaDevices?.getUserMedia)throw Error('请用 HTTPS 地址，并在 Safari／Chrome 中打开。');
   const stream=await env.navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:'user',width:{ideal:640},height:{ideal:480},frameRate:{ideal:30,max:30}}});
   if(token!==this.token){stream.getTracks().forEach(t=>t.stop());return;}this.stream=stream;
   const video=env.document.createElement('video');this.video=video;video.muted=true;video.playsInline=true;video.setAttribute('playsinline','');video.style.cssText='position:fixed;width:1px;height:1px;opacity:0;pointer-events:none';video.srcObject=stream;env.document.body.append(video);await video.play();if(token!==this.token)return;
   this.canvas.width=640;this.canvas.height=Math.round(640*(video.videoHeight||480)/(video.videoWidth||640));
   const capture=env.document.createElement('canvas');capture.width=this.canvas.width;capture.height=this.canvas.height;const ctx=capture.getContext('2d'),visible=this.canvas.getContext('2d');
   const worker=new env.Worker(new URL('./worker.js',import.meta.url));this.worker=worker;let ready=false,busy=false,lastTime=-1;
   this.timer=env.setTimeout(()=>fail(Error('识别模型加载超时，请停止后重试；首次加载需要下载模型。')),30000);
   worker.onmessage=({data})=>{
    if(token!==this.token)return;
    if(data.type==='ready'){ready=true;env.clearTimeout(this.timer);this.onState('ready');}
    else if(data.type==='sample'){
     busy=false;visible.drawImage(capture,0,0);visible.strokeStyle='#ffdc80';visible.lineWidth=2;visible.fillStyle='#75ffc1';
     const edges=[[0,1],[1,2],[2,3],[3,4],[0,5],[5,6],[6,7],[7,8],[5,9],[9,10],[10,11],[11,12],[9,13],[13,14],[14,15],[15,16],[13,17],[17,18],[18,19],[19,20],[0,17]];
     for(const hand of data.hands){const ps=hand.points;for(const [a,b] of edges){visible.beginPath();visible.moveTo(ps[a][0]*capture.width,ps[a][1]*capture.height);visible.lineTo(ps[b][0]*capture.width,ps[b][1]*capture.height);visible.stroke();}for(const [x,y] of ps){visible.beginPath();visible.arc(x*capture.width,y*capture.height,3,0,Math.PI*2);visible.fill();}}
     this.onSample(data);
    }else if(data.type==='error')fail(Error(data.message));
   };worker.onerror=e=>fail(Error(e.message));worker.postMessage({type:'init'});
   const tick=async()=>{
    if(token!==this.token)return;this.raf=env.requestAnimationFrame(tick);
    if(!ready||busy||video.readyState<2||video.currentTime===lastTime||env.document.hidden)return;
    busy=true;lastTime=video.currentTime;
    try{ctx.setTransform(-1,0,0,1,capture.width,0);ctx.drawImage(video,0,0,capture.width,capture.height);const frame=await env.createImageBitmap(capture);if(token!==this.token){frame.close();return;}worker.postMessage({type:'frame',frame,time:env.performance.now(),width:capture.width,height:capture.height},[frame]);}
    catch(e){fail(e);}
   };this.raf=env.requestAnimationFrame(tick);stream.getVideoTracks()[0].onended=()=>fail(Error('摄像头已断开，请重新启动。'));
  }catch(e){fail(e);}
 }
}
