// Uses the same pinned MediaPipe release as the desktop trial; two hands, no pose replay.
self.exports={};
let detector;
self.onmessage=async({data})=>{
 if(data.type==='init'){
  try{
   importScripts('../vendor/vision_bundle.js');
   const {FilesetResolver,HandLandmarker}=self.exports;
   const vision=await FilesetResolver.forVisionTasks(new URL('../vendor/wasm',self.location.href).href);
   detector=await HandLandmarker.createFromOptions(vision,{baseOptions:{modelAssetPath:new URL('../vendor/hand_landmarker.task',self.location.href).href,delegate:'CPU'},runningMode:'VIDEO',numHands:2,minHandDetectionConfidence:.65,minTrackingConfidence:.65});
   postMessage({type:'ready'});
  }catch(e){postMessage({type:'error',message:String(e)});}return;
 }
 if(data.type!=='frame')return;
 try{const r=detector.detectForVideo(data.frame,data.time);postMessage({type:'sample',time:data.time,aspect:data.width/data.height,hands:r.landmarks.map((ps,i)=>({side:r.handedness[i]?.[0]?.categoryName||'',points:ps.map(p=>[p.x,p.y,p.z])}))});}
 catch(e){postMessage({type:'error',message:String(e)});}
 finally{data.frame.close();}
};
