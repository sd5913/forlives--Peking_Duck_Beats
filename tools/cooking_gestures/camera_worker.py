"""Capture/infer on this process's main thread (required for macOS permission)."""
import argparse
import base64
import json
import time
from dataclasses import asdict
from recognizer import extract
from lab import EDGES

def send(data):
    print(json.dumps(data),flush=True)

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--index',type=int,default=0)
    args=parser.parse_args()
    capture=None
    try:
        import cv2
        import mediapipe as mp
        if not hasattr(mp,'solutions'): raise RuntimeError('Use the pinned MediaPipe camera environment')
        capture=cv2.VideoCapture(args.index)
        if not capture.isOpened():
            raise RuntimeError('Camera permission / device unavailable. Allow Terminal or Python in macOS Camera settings, or desktop camera apps in Windows; close other camera apps.')
        with mp.solutions.hands.Hands(max_num_hands=2,model_complexity=1,
                min_detection_confidence=.65,min_tracking_confidence=.65) as model:
            while True:
                ok,frame=capture.read()
                if not ok: raise RuntimeError('Camera frame could not be read')
                frame=cv2.flip(frame,1)
                if frame.shape[1]>640: frame=cv2.resize(frame,(640,round(frame.shape[0]*640/frame.shape[1])))
                stamp=time.monotonic()
                result=model.process(cv2.cvtColor(frame,cv2.COLOR_BGR2RGB))
                hands=[];height,width=frame.shape[:2]
                for raw,side in zip(result.multi_hand_landmarks or [],result.multi_handedness or []):
                    points=[[p.x,p.y,p.z] for p in raw.landmark]
                    hand=extract(points,side.classification[0].label,width/height)
                    if hand: hands.append(asdict(hand))
                    pixels=[(int(p[0]*width),int(p[1]*height)) for p in points]
                    for a,b in EDGES: cv2.line(frame,pixels[a],pixels[b],(100,215,255),2)
                    for point in pixels: cv2.circle(frame,point,3,(100,255,140),-1)
                ok,encoded=cv2.imencode('.jpg',frame,[cv2.IMWRITE_JPEG_QUALITY,80])
                send({'type':'frame','timestamp':stamp,'hands':hands,'jpg':base64.b64encode(encoded).decode() if ok else ''})
    except Exception as error:
        send({'type':'error','message':str(error)});return 1
    except (KeyboardInterrupt,BrokenPipeError): pass
    finally:
        if capture is not None: capture.release()
    return 0
if __name__=='__main__': raise SystemExit(main())
