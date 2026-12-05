// Browser port of tools/cooking_gestures/recognizer.py. Thresholds are trial values.
export const ACTIONS=['turn','lift','chop','place','spread','roll'];
const distance=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const wrap=a=>Math.atan2(Math.sin(a),Math.cos(a));
export function extract(points,side,aspect=1){
 if(points.length!==21 || !points.every(p=>p.length>=2&&p.every(Number.isFinite)))return null;
 const p=points.map(v=>[v[0]*aspect,v[1]]),dist=(a,b)=>distance(p[a],p[b]),size=dist(0,9);
 if(size<.025||size>.8)return null;
 const center=[0,1].map(d=>[0,5,9,13,17].reduce((s,i)=>s+p[i][d],0)/5);
 const folded=[[8,6],[12,10],[16,14],[20,18]].filter(([tip,pip])=>dist(tip,0)<dist(pip,0)*1.12).length;
 return {side,x:center[0],y:center[1],size,pinch:dist(4,8)/size,grip:folded>=3,angle:Math.atan2(p[17][1]-p[5][1],p[17][0]-p[5][0])};
}
export class Recognizer{
 constructor(){this.action='place';this.reset();}
 reset(){Object.assign(this,{path:[],anchor:null,previous:null,pinched:false,folded:false,locked:false,rest:0,last_time:null,last_emit:-100,home:null,identity:null,hand_origins:null,progress:0,status:'Show your hand and hold still briefly'});}
 select(action){if(!ACTIONS.includes(action))throw Error('Unknown cooking motion');this.action=action;this.reset();}
 cancel(message){this.reset();this.status=message;return null;}
 update(hands,now){
  if(!Number.isFinite(now))return this.cancel('Invalid timestamp; reset');
  if(this.last_time!==null&&(now<=this.last_time||now-this.last_time>.22))return this.cancel('Tracking gap; start a fresh motion');
  const dt=this.last_time===null?0:Math.min(.1,now-this.last_time);this.last_time=now;
  if(hands.length!==(this.action==='roll'?2:1))return this.cancel(this.action==='roll'?'Show both hands':'Show one hand');
  if(hands.some(h=>h.size<=0||![h.x,h.y,h.size,h.pinch,h.angle].every(Number.isFinite)))return this.cancel('Invalid hand geometry');
  hands=[...hands].sort((a,b)=>a.x-b.x);const identity=hands.map(h=>h.side);
  if(new Set(identity).size!==identity.length)return this.cancel('Hand identity ambiguous; separate your hands');
  if(this.identity!==null&&JSON.stringify(identity)!==JSON.stringify(this.identity))return this.cancel('Hand changed; start again');
  this.identity=identity;const h=hands[0],center=[hands.reduce((s,h)=>s+h.x,0)/hands.length,hands.reduce((s,h)=>s+h.y,0)/hands.length],size=hands.reduce((s,h)=>s+h.size,0)/hands.length;
  if(this.previous!==null){const travel=distance(center,this.previous)/size;if(travel>1.8)return this.cancel('Tracking jumped; start again');this.rest=travel<.10?this.rest+dt:0;}
  this.previous=center;const closed=hands.every(h=>h.pinch<.36),opened=hands.every(h=>h.pinch>.62);
  if(this.locked){let release=['lift','place','roll'].includes(this.action)?opened:this.rest>=.22;if(this.action==='chop')release=this.home!==null&&center[1]<this.home+.18*size;
   if(now-this.last_emit>.45&&release){this.reset();this.status='Ready for a new motion';}else this.status='Completed; release / return before repeating';return null;}
  if(this.anchor===null){
   if(['place','lift','roll'].includes(this.action)&&!closed){this.status=this.action==='roll'?'Pinch both wrap edges':'Pinch thumb and index finger';return null;}
   if(['turn','chop','spread'].includes(this.action)&&!(h.grip||closed)){this.status='Loosely grip the imaginary handle';return null;}
   this.anchor=[center,size,now,h.angle,Math.abs(hands.at(-1).x-hands[0].x)];this.pinched=closed;this.hand_origins=hands.map(h=>[h.x,h.y]);this.status='Grip detected; begin the cooking motion';return null;
  }
  const [origin,scale,begin,angle,gap]=this.anchor,elapsed=now-begin;
  if(elapsed>3)return this.cancel('Motion timed out; try one clear motion');
  const dx=(center[0]-origin[0])/scale,dy=(center[1]-origin[1])/scale;
  this.path.push([now,...center,h.angle]);if(this.path.length>150)this.path.shift();let done=false;
  if(this.action==='place'){
   this.progress=Math.min(1,Math.max(0,dy)/.40);this.status='Move down toward the pancake, then release';done=opened&&dy>=.40&&elapsed>=.15;
   if(opened&&!done)return this.cancel('Released before moving down; try again');
  }else if(this.action==='lift'){
   this.progress=Math.min(1,Math.max(0,-dy)/.65);this.status='Keep pinching and lift upward';done=closed&&-dy>=.65&&elapsed>=.15;if(opened)return this.cancel('Grip released before lifting');
  }else if(this.action==='chop'){
   this.progress=Math.min(1,Math.max(0,dy)/.65);this.status='Short downward cut; raise back after each cut';done=h.grip&&dy>=.65&&Math.abs(dx)<.65&&elapsed>=.12&&elapsed<=1.2;
  }else if(this.action==='turn'){
   const angles=[angle,...this.path.map(p=>p[3])],turn=angles.slice(1).reduce((s,b,i)=>s+wrap(b-angles[i]),0);this.progress=Math.min(1,Math.abs(turn)/(55*Math.PI/180));this.status='Twist the imaginary duck hook; keep wrist in view';done=(h.grip||closed)&&Math.abs(turn)>=55*Math.PI/180&&elapsed>=.18&&elapsed<=1.8&&Math.hypot(dx,dy)<1.3;
  }else if(this.action==='spread'){
   if(!(h.grip||closed))return this.cancel('Keep holding the imaginary spoon');
   const pts=this.path.map(p=>[p[1],p[2]]);
   if(pts.length>=10){const xs=pts.map(p=>p[0]),ys=pts.map(p=>p[1]),cx=(Math.max(...xs)+Math.min(...xs))/2,cy=(Math.max(...ys)+Math.min(...ys))/2;
    const radii=pts.map(([x,y])=>Math.hypot(x-cx,y-cy)/scale),angles=pts.map(([x,y])=>Math.atan2(y-cy,x-cx)),steps=angles.slice(1).map((b,i)=>wrap(b-angles[i]));
    const sweep=Math.abs(steps.reduce((s,v)=>s+v,0)),coherence=sweep/Math.max(1e-6,steps.reduce((s,v)=>s+Math.abs(v),0)),mean=radii.reduce((s,v)=>s+v,0)/radii.length;
    this.progress=Math.min(1,sweep/(Math.PI*1.75));done=elapsed>=.35&&elapsed<=2.8&&mean>.22&&mean<1.5&&Math.min(...radii)>.10&&Math.max(...radii)/Math.max(.01,Math.min(...radii))<3&&sweep>Math.PI*1.75&&coherence>.82&&distance(pts[0],pts.at(-1))/scale<.5;
   }this.status='Draw one small circle with the spoon hand';
  }else if(this.action==='roll'){
   if(!closed)return this.cancel('Keep both edges pinched until the push finishes');if(gap<.8*scale)return this.cancel('Begin with hands separated at the wrap edges');
   const left=(hands[0].x-this.hand_origins[0][0])/scale,right=(this.hand_origins[1][0]-hands[1].x)/scale,inward=2*Math.min(left,right),push=Math.min(...hands.map((h,i)=>(h.y-this.hand_origins[i][1])/scale));
   this.folded=this.folded||inward>=.40;this.progress=.5*Math.min(1,Math.max(0,inward)/.40)+(this.folded?.5*Math.min(1,Math.max(0,push)/.50):0);this.status=this.folded?'Edges folded; push forward and slightly down together':'Fold edges inward';done=this.folded&&push>=.50&&elapsed>=.25&&elapsed<=2.8;
  }
  if(done){this.locked=true;this.last_emit=now;this.home=origin[1];this.progress=1;this.status='Motion complete';return {action:this.action,timestamp:now,duration:Math.round(elapsed*1000)/1000};}return null;
 }
}
