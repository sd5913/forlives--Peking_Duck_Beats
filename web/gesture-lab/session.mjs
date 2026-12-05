import {Recognizer} from './recognizer.mjs';
export const FLOW=[...Array.from({length:3},(_,i)=>[['turn',`第 ${i+1} 只鸭：转鸭`],['lift',`第 ${i+1} 只鸭：出炉`]]).flat(),...Array.from({length:3},(_,i)=>[['chop',`第 ${i+1} 盘：第 1 刀`],['chop',`第 ${i+1} 盘：第 2 刀`],['chop',`第 ${i+1} 盘：第 3 刀`],['lift',`第 ${i+1} 盘：送盘`]]).flat(),...['鸭片','山楂','葱丝','黄瓜'].map(n=>['place',`放入${n}`]),['spread','抹酱'],['roll','卷饼']];
export class TrialSession{
 constructor(){this.motion=new Recognizer();this.results=[];this.events=[];this.attempt=null;this.flowStep=null;this.ready=false;this.lastFrame=null;}
 finish(outcome,now){if(!this.attempt)return;this.results.push({...this.attempt,outcome,duration:Math.round((now-this.attempt.started)*1000)/1000});this.attempt=null;}
 select(action,now){this.finish('cancelled',now);this.motion.select(action);}
 reset(now){this.finish('cancelled',now);this.motion.reset();}
 startAttempt(now){if(!this.ready||this.lastFrame===null||now-this.lastFrame>.5)throw Error('请先启动摄像头，等画面和骨架跟踪准备好。');if(this.attempt)throw Error('当前测试尚未结束。');this.motion.reset();this.attempt={expected:this.motion.action,started:now,source:'browser-camera'};}
 update(hands,now){this.lastFrame=now;this.tick(now);const e=this.motion.update(hands,now);if(e){const event={...e,wall_time:new Date().toLocaleTimeString()};this.events.push(event);if(this.events.length>500)this.events.shift();if(this.attempt)this.finish('detected',now);}return e;}
 tick(now){if(this.attempt&&now-this.attempt.started>=5)this.finish('no_detection',now);}
 stop(now){this.finish('camera_stopped',now);this.ready=false;this.lastFrame=null;this.motion.reset();}
 markFalse(now){const e=this.events.at(-1);if(!e||e.marked_false)throw Error('没有可以标记的新识别记录。');e.marked_false=true;this.results.push({expected:e.action,started:now,outcome:'user_marked_false_trigger',event_timestamp:e.timestamp});}
 flow(now){this.flowStep=0;this.select(FLOW[0][0],now);}
 next(now){if(this.flowStep===null||this.flowStep+1>=FLOW.length)return;this.flowStep++;this.select(FLOW[this.flowStep][0],now);}
 export(){return {version:'cooking-motion-web-0.2',rule_source:'feature/real-cooking-gesture-lab / recognizer.py',human_accuracy_verified:false,recognition_scope:'2D landmark motion prototype; not rhythm-game scoring',results:this.results,events:this.events};}
}
