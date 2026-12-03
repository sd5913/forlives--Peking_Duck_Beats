"""Local camera motion lab. Start with the existing .venv-gesture Python."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Lock, Thread, Event
import argparse
import json
import math
import time
import webbrowser
import subprocess
import sys
import base64
from recognizer import Recognizer, Hand, ACTIONS

ROOT = Path(__file__).resolve().parent
EDGES = [(0,1),(1,2),(2,3),(3,4),(0,5),(5,6),(6,7),(7,8),(5,9),(9,10),(10,11),(11,12),(9,13),(13,14),(14,15),(15,16),(13,17),(17,18),(18,19),(19,20),(0,17)]
# Matches the current three-duck shift without changing its game rules.
FLOW = ([(a,f'Duck {i}: {a}') for i in range(1,4) for a in ('turn','lift')]
        +[(a,f'Plate {i}: {a}') for i in range(1,4) for a in ('chop','chop','chop','lift')]
        +[(a,label) for a,label in [('place','Sliced duck'),('place','Hawthorn'),('place','Scallion'),('place','Cucumber'),('spread','Sauce'),('roll','Roll wrap')]])

class Lab:
    def __init__(self, camera_index):
        self.lock = Lock()
        self.motion = Recognizer()
        self.running = False
        self.stop = Event()
        self.thread = None
        self.worker = None
        self.camera_index = camera_index
        self.jpg = None
        self.frames = 0
        self.fps = 0
        self.hands = 0
        self.error = ''
        self.history = []
        self.results = []
        self.attempt = None
        self.flow_step = None

    def snapshot(self):
        with self.lock:
            now = time.monotonic()
            if self.attempt and now-self.attempt['started'] > 5:
                self.results.append({**self.attempt,'outcome':'no_detection','duration':5.0})
                self.attempt = None
            return {'action':self.motion.action,'running':self.running,'frames':self.frames,
                    'fps':round(self.fps,1),'hands':self.hands,'status':self.motion.status,
                    'progress':round(self.motion.progress,3),'error':self.error,
                    'events':self.history[-8:],'results':self.results[-12:],
                    'attempt':bool(self.attempt),'flow_step':self.flow_step,
                    'flow_label':FLOW[self.flow_step][1] if self.flow_step is not None else '',
                    'flow_total':len(FLOW),'source':'camera','camera_frames_received':self.frames>0,'human_accuracy_verified':False}

    def control(self, data):
        command=data.get('command')
        if command == 'start':
            with self.lock:
                if self.running: return
                self.stop.clear()
                self.running=True
                self.error=''
                self.frames=0;self.fps=0
                self.motion.reset()
                self.thread=Thread(target=self.camera,daemon=True)
                self.thread.start()
            return
        if command == 'stop':
            self.stop.set()
            if self.worker is not None and self.worker.poll() is None:
                self.worker.terminate()
            return
        with self.lock:
            if command == 'select':
                if self.attempt:
                    self.results.append({**self.attempt,'outcome':'cancelled'})
                    self.attempt=None
                self.motion.select(data.get('action'))
                self.flow_step=None
            elif command == 'flow':
                self.flow_step=0
                self.motion.select(FLOW[0][0])
                self.attempt=None
            elif command == 'next':
                if self.flow_step is not None and self.flow_step < len(FLOW)-1:
                    self.flow_step+=1
                    self.motion.select(FLOW[self.flow_step][0])
                    self.attempt=None
            elif command == 'reset':
                self.motion.reset()
            elif command == 'attempt':
                if not self.running or self.frames == 0:
                    raise ValueError('Start the camera and show your hand first')
                if self.attempt:
                    self.results.append({**self.attempt,'outcome':'cancelled'})
                self.motion.reset()
                self.attempt={'expected':self.motion.action,'started':time.monotonic(),'source':'camera'}
            elif command == 'false_trigger':
                if self.history:
                    event=self.history[-1]
                    if not event.get('marked_false'):
                        event['marked_false']=True
                        self.results.append({'expected':self.motion.action,'detected':event['action'],'outcome':'user_marked_false_trigger','source':'camera'})
            else:
                raise ValueError('Unknown command')

    def camera(self):
        worker=None
        try:
            worker=subprocess.Popen([sys.executable,str(ROOT/'camera_worker.py'),'--index',str(self.camera_index)],
                                    stdout=subprocess.PIPE,text=True,bufsize=1)
            self.worker=worker
            frame_start=time.monotonic();count=0
            for line in worker.stdout:
                if self.stop.is_set(): break
                try: packet=json.loads(line)
                except json.JSONDecodeError: continue
                if packet.get('type')=='error': raise RuntimeError(packet['message'])
                if packet.get('type')!='frame': continue
                stamp=packet['timestamp'];hands=[Hand(**h) for h in packet['hands']]
                with self.lock:
                    event=self.motion.update(hands,stamp)
                    self.hands=len(hands);self.frames+=1
                    if event:
                        event.update(source='camera',frame=self.frames,wall_time=time.strftime('%H:%M:%S'))
                        self.history.append(event);self.history=self.history[-200:]
                        if self.attempt:
                            elapsed=stamp-self.attempt['started']
                            self.results.append({**self.attempt,'detected':event['action'] if elapsed<=5 else None,
                                'outcome':'detected' if elapsed<=5 else 'no_detection','duration':round(elapsed,3)})
                            self.attempt=None
                    count+=1
                    if stamp-frame_start>=1:
                        self.fps=count/(stamp-frame_start);count=0;frame_start=stamp
                    self.jpg=base64.b64decode(packet['jpg']) if packet['jpg'] else None
            if not self.stop.is_set() and not self.error:
                raise RuntimeError('Camera worker stopped. Check permission and the terminal log.')
        except Exception as error:
            with self.lock: self.error=str(error)
        finally:
            if worker is not None:
                if worker.poll() is None: worker.terminate()
                try: worker.wait(timeout=3)
                except subprocess.TimeoutExpired: worker.kill();worker.wait()
                if worker.stdout: worker.stdout.close()
            with self.lock:
                self.running=False;self.hands=0;self.jpg=None;self.fps=0
                self.motion.reset()
                if self.attempt:
                    self.results.append({**self.attempt,'outcome':'camera_stopped'})
                    self.attempt=None


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--port',type=int,default=8766)
    parser.add_argument('--camera-index',type=int,default=0)
    parser.add_argument('--open',action='store_true')
    args=parser.parse_args()
    lab=Lab(args.camera_index)
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args): pass
        def reply(self,content,mime='application/json',status=200):
            if isinstance(content,dict): content=json.dumps(content,ensure_ascii=False).encode()
            self.send_response(status)
            self.send_header('Content-Type',mime)
            self.send_header('Cache-Control','no-store')
            self.send_header('X-Content-Type-Options','nosniff')
            self.send_header('Content-Length',str(len(content)))
            self.end_headers()
            try: self.wfile.write(content)
            except (BrokenPipeError,ConnectionResetError): pass
        def do_GET(self):
            path=self.path.split('?')[0]
            if path=='/state': return self.reply(lab.snapshot())
            if path=='/export':
                lab.snapshot()
                with lab.lock:
                    return self.reply({'version':'cooking-motion-lab-0.1','kind':'local_team_trial',
                        'claims':'No human accuracy claim; trial labels require tester review',
                        'video_saved':False,'results':lab.results,'events':lab.history})
            if path=='/frame':
                with lab.lock: jpg=lab.jpg
                return self.reply(jpg or b'', 'image/jpeg',200 if jpg else 204)
            if path=='/': file=ROOT/'web/index.html'
            elif path.startswith('/icons/') and path[7:] in [a+'.svg' for a in ACTIONS]:
                file=ROOT.parents[1]/'docs/design/cooking_gestures_v2/icons'/path[7:]
            else: return self.reply({'error':'Not found'},status=404)
            return self.reply(file.read_bytes(),'image/svg+xml' if file.suffix=='.svg' else 'text/html; charset=utf-8')
        def do_POST(self):
            origin=self.headers.get('Origin','')
            if origin and origin not in (f'http://127.0.0.1:{args.port}',f'http://localhost:{args.port}'):
                return self.reply({'error':'Local origin required'},status=403)
            if self.path!='/control': return self.reply({'error':'Not found'},status=404)
            try:
                length=int(self.headers.get('Content-Length','0'))
                if not 0<length<=1024: raise ValueError('Invalid request length')
                lab.control(json.loads(self.rfile.read(length)))
                self.reply({'ok':True})
            except (ValueError,TypeError,json.JSONDecodeError) as error:
                self.reply({'error':str(error)},status=400)
    server=ThreadingHTTPServer(('127.0.0.1',args.port),Handler)
    print(f'Cooking motion lab: http://127.0.0.1:{args.port} (camera OFF until Start Camera)',flush=True)
    if args.open: webbrowser.open(f'http://127.0.0.1:{args.port}')
    try: server.serve_forever()
    except KeyboardInterrupt: pass
    finally:
        lab.stop.set()
        if lab.worker is not None and lab.worker.poll() is None: lab.worker.terminate()
        if lab.thread: lab.thread.join(timeout=5)
        server.server_close()

if __name__=='__main__': main()
