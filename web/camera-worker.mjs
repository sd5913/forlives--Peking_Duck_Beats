// MediaPipe's WASM loader uses importScripts, so this must be a classic worker.
self.exports={};
importScripts('./vendor/vision_bundle.js');
const {HandLandmarker, FilesetResolver}=self.exports;
let fingerCount;

let detector, previous, lastSeen=0, side='', candidate='', sideFrames=0;
self.onmessage=async ({data}) => {
  if (data.type==='init') {
    try {
      ({fingerCount}=await import('./gesture-math.mjs'));
      const vision=await FilesetResolver.forVisionTasks(new URL('./vendor/wasm', self.location.href).href);
      detector=await HandLandmarker.createFromOptions(vision, {
        baseOptions:{modelAssetPath:new URL('./vendor/hand_landmarker.task', self.location.href).href,delegate:'CPU'},
        runningMode:'VIDEO',numHands:2,minHandDetectionConfidence:.55,minTrackingConfidence:.45,
      });
      postMessage({type:'ready'});
    } catch(error) {postMessage({type:'error',message:String(error)});}
    return;
  }
  if (data.type!=='frame') return;
  try {
    const result=detector.detectForVideo(data.frame,data.time);
    let sample={type:'sample',number:-1,hand:[],side:''};
    if (result.landmarks.length) {
      const label=result.handedness[0]?.[0]?.categoryName || '';
      if(label===candidate) sideFrames++; else {candidate=label;sideFrames=1;}
      if(!side || sideFrames>=3) side=label;
      sample={type:'sample',number:fingerCount(result.landmarks[0]),hand:result.landmarks[0].map(p=>[p.x,p.y]),side};
      previous=sample;lastSeen=data.time;
    } else if(previous && data.time-lastSeen<220) sample=previous;
    else {previous=null;side='';candidate='';sideFrames=0;}
    // Only fresh detections feed cooking motions; preview grace never replays an action.
    sample={...sample,hands:result.landmarks.map((points,i)=>({side:result.handedness[i]?.[0]?.categoryName||'',points:points.map(p=>[p.x,p.y])})),aspect:data.frame.width/data.frame.height,timestamp:data.time/1000};
    postMessage(sample);
  } catch(error) {postMessage({type:'error',message:String(error)});}
  finally {data.frame.close();}
};
