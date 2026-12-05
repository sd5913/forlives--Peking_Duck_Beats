// Browser camera adapter. Video never leaves the device; only landmarks reach Godot.
(() => {
  let stream,video,worker,frameId,active=false,busy=false,ready=false,generation=0,lastTime=-1;
  const buildRevision="__MK_BUILD_REVISION__";
  const packets=[];
  const frame=document.createElement('canvas');frame.width=480;frame.height=270;
  const ctx=frame.getContext('2d');
  const push=p=>{packets.push(p);if(packets.length>32)packets.shift();};
  const status=(message,running)=>push({type:'status',message,running});
  function release(){
    active=false;ready=false;busy=false;
    cancelAnimationFrame(frameId);
    worker?.terminate();worker=null;
    stream?.getTracks().forEach(t=>t.stop());stream=null;
    video?.remove();video=null;
  }
  function fail(error){
    release();
    const denied=['NotAllowedError','PermissionDeniedError'].includes(error?.name);
    const missing=error?.name==='NotFoundError';
    status(denied?'Camera permission denied · allow camera in your browser and retry':missing?'No camera found · connect a camera and retry':'Camera could not start · retry or open this link in Safari / Chrome',false);
    console.warn('Camera start failed',error);
  }
  async function start(){
    if(active)return;
    const token=++generation;active=true;lastTime=-1;
    status('Camera starting · allow access if prompted',true);
    try{
      if(!window.isSecureContext || !navigator.mediaDevices?.getUserMedia)throw new Error('Camera requires HTTPS');
      // Request permission directly from the player's click, before model loading.
      const acquired=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:'user',width:{ideal:640},height:{ideal:360},frameRate:{ideal:30,max:30}}});
      if(token!==generation){acquired.getTracks().forEach(t=>t.stop());return;}
      stream=acquired;
      video=document.createElement('video');video.muted=true;video.playsInline=true;video.autoplay=true;
      video.setAttribute('playsinline','');video.setAttribute('webkit-playsinline','');
      video.style.cssText='position:fixed;width:1px;height:1px;opacity:0;pointer-events:none;bottom:0;left:0';
      video.srcObject=stream;document.body.append(video);await video.play();
      if(token!==generation)return;
      const workerUrl=new URL('camera-worker.mjs',document.baseURI);
      workerUrl.searchParams.set('rev',buildRevision);
      worker=new Worker(workerUrl);
      worker.onmessage=({data})=>{
        if(token!==generation)return;
        if(data.type==='ready'){ready=true;status('Camera connected · show a stable gesture; lower hand between actions',true);}
        else if(data.type==='sample'){busy=false;push(data);}
        else if(data.type==='error')fail(new Error(data.message));
      };
      worker.onerror=e=>fail(new Error(e.message));
      worker.postMessage({type:'init'});
      const tick=async()=>{
        if(!active || token!==generation)return;
        frameId=requestAnimationFrame(tick);
        if(!ready || busy || video.readyState<2 || video.currentTime===lastTime || document.hidden)return;
        busy=true;lastTime=video.currentTime;
        try{
          // Match desktop inference: mirror the actual pixels, not only the preview.
          ctx.setTransform(-1,0,0,1,frame.width,0);
          ctx.drawImage(video,0,0,frame.width,frame.height);
          const bitmap=await createImageBitmap(frame);
          if(!active || token!==generation){bitmap.close();return;}
          worker.postMessage({type:'frame',frame:bitmap,time:performance.now()},[bitmap]);
        }catch(error){if(token===generation)fail(error);}
      };
      frameId=requestAnimationFrame(tick);
      stream.getVideoTracks()[0].onended=()=>{if(active)fail(new Error('Camera disconnected'));};
    }catch(error){if(token===generation)fail(error);}
  }
  function stop(){generation++;release();packets.length=0;status('Camera stopped · use action cards or keyboard',false);}
  window.MKCamera={start,stop,drain:()=>JSON.stringify(packets.splice(0))};
  window.addEventListener('pagehide',stop);
  const mount=()=>{
    const rotate=document.createElement('div');rotate.id='rotate-hint';
    rotate.textContent='Rotate your phone to landscape · 请横屏游玩';document.body.append(rotate);
    const help=document.createElement('div');help.id='web-help';
    help.textContent='Touch to select · Camera stays on your device · 横屏游玩，摄像头画面仅在本机处理';
    document.body.append(help);
  };
  if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',mount);else mount();
})();
