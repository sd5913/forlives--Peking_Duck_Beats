import {extract} from './recognizer.mjs';import {TrialSession,FLOW} from './session.mjs';import {Camera} from './camera.mjs';import {names,descriptions,translation} from './content.mjs';
const $=s=>document.querySelector(s),session=new TrialSession(),now=()=>performance.now()/1000;
const rules={turn:'判定点：保持握持，掌轴累计转过 55° 的第一帧；0.18–1.8 秒内，掌心偏移小于 1.3 掌长。',lift:'判定点：保持捏合，上提到 0.65 掌长时触发；不等松手。',chop:'判定点：保持握持，下切到 0.65 掌长时计一刀；0.12–1.2 秒内，抬回后才能切下一刀。',place:'判定点：先捏住，下移至少 0.40 掌长，随后松开的第一帧触发；提前松开取消。',spread:'判定点：握勺画圈超过约 315°，回到起点 0.5 掌长内；0.35–2.8 秒，轨迹需连贯且圆度合格。',roll:'判定点：双手捏边，各向内至少 0.20 掌长，再各下移到起势下方 0.50 掌长时触发；0.25–2.8 秒。'};
let frames=0,hands=0,fps=0,started=0,error='',state='off',lastAction='';
const camera=new Camera({canvas:$('#camera'),onState:s=>{state=s;if(s==='ready'){session.ready=true;started=now();frames=0;}if(s==='off'){session.stop(now());frames=0;hands=0;fps=0;$('#camera').getContext('2d').clearRect(0,0,$('#camera').width,$('#camera').height);}render();},onError:e=>{error=e.name==='NotAllowedError'?'摄像头权限未允许。请在浏览器地址栏允许摄像头后重试。':String(e.message);render();},onSample:data=>{
 const features=data.hands.map(h=>extract(h.points,h.side,data.aspect)).filter(Boolean);frames++;hands=features.length;fps=Math.round(frames/Math.max(.1,now()-started));session.update(features,data.time/1000);render();
}});
function rowCells(values){const tr=document.createElement('tr');for(const v of values){const td=document.createElement('td');td.textContent=v;tr.append(td);}return tr;}
function render(){
 const action=session.motion.action;if(lastAction!==action){lastAction=action;$('#icon').src=`icons/${action}.png`;$('#title').textContent=names[action];$('#how').textContent=descriptions[action];$('#rule').textContent=rules[action];$('#family').textContent=['lift','place'].includes(action)?'拿放动作家族':'烹饪动作';document.querySelectorAll('[data-action]').forEach(b=>b.classList.toggle('active',b.dataset.action===action));}
 $('#progress').value=session.motion.progress;$('#live').textContent=translation[session.motion.status]||session.motion.status;
 $('#off').style.display=state==='ready'&&frames?'none':'grid';$('#off').textContent=state==='starting'?'正在申请摄像头并加载识别模型…':'摄像头尚未启动';
 $('#stats').textContent=`${state==='ready'?'摄像头运行中':state==='starting'?'正在启动':'摄像头关闭'} · ${hands} 只手 · ${fps} FPS · ${frames} 帧${session.attempt?' · 5 秒测试进行中':''}`;$('#error').textContent=error;
 $('#flow').textContent=session.flowStep===null?'自由练习：选择一个动作测试。':`方案练习 ${session.flowStep+1}/${FLOW.length}：${FLOW[session.flowStep][1]}。完成后手动点下一步。`;
 $('#next').disabled=session.flowStep===null||session.flowStep+1>=FLOW.length;
 $('#events').replaceChildren(...session.events.slice(-30).reverse().map(e=>{const d=document.createElement('div');d.textContent=`${e.wall_time} ${names[e.action]} · ${e.duration} 秒${e.marked_false?'（手动标记误触发）':''}`;return d;}));
 const resultNames={detected:'已识别（请核对）',no_detection:'5 秒内未识别',cancelled:'已取消',camera_stopped:'摄像头停止',user_marked_false_trigger:'手动标记误触发'};
 $('#trials').replaceChildren(...session.results.slice(-50).reverse().map(r=>rowCells([names[r.expected],resultNames[r.outcome],r.duration===undefined?'—':`${r.duration} 秒`])));
}
window.cmd=async(command,extra={})=>{error='';try{
 if(command==='start')await camera.start();else if(command==='stop')camera.stop();else if(command==='select'){session.flowStep=null;session.select(extra.action,now());}else if(command==='reset')session.reset(now());else if(command==='attempt')session.startAttempt(now());else if(command==='false_trigger')session.markFalse(now());else if(command==='flow')session.flow(now());else if(command==='next')session.next(now());
}catch(e){error=e.message;}render();};
window.download=()=>{const url=URL.createObjectURL(new Blob([JSON.stringify(session.export(),null,2)],{type:'application/json'})),a=document.createElement('a');a.href=url;a.download='cooking-gesture-trial.json';a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);};
for(const action of Object.keys(names)){const b=document.createElement('button'),img=document.createElement('img');img.src=`icons/${action}.png`;img.alt='';b.dataset.action=action;b.append(img,document.createTextNode(names[action]));b.onclick=()=>window.cmd('select',{action});$('#actions').append(b);}
window.addEventListener('pagehide',()=>camera.stop());document.addEventListener('visibilitychange',()=>{if(document.hidden)camera.stop();});
setInterval(()=>{session.tick(now());render();},200);render();
