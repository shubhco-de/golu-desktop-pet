#!/usr/bin/env python3
"""Generate original Golu chibi sprites (transparent PNG) with Pillow."""
from PIL import Image, ImageDraw
import math, os
S=4; W=160; H=160
OUT=os.path.join(os.path.dirname(__file__),'..','Resources','sprites')
os.makedirs(OUT,exist_ok=True)
SKIN=(255,205,170,255); HAIR=(38,30,42,255); HOOD=(124,77,255,255)
LIME=(198,241,53,255); DARK=(25,22,32,255); WHITE=(255,255,255,255)
PINK=(255,150,170,255); SHOE=(30,30,38,255)

def canvas():
    im=Image.new('RGBA',(W*S,H*S),(0,0,0,0)); return im,ImageDraw.Draw(im)
def e(d,box,fill): d.ellipse([x*S for x in box],fill=fill)
def r(d,box,fill,rad=8): d.rounded_rectangle([x*S for x in box],radius=rad*S,fill=fill)
def line(d,pts,fill,width=5): d.line([(x*S,y*S) for x,y in pts],fill=fill,width=width*S,joint='curve')
def save(im,name):
    im.resize((W,H),Image.LANCZOS).save(os.path.join(OUT,name)); print(name)

def draw(pose):
    im,d=canvas()
    bob={'idle':0,'walk1':-2,'walk2':2,'sit':10,'fall':0,'dance':-4,'angry':0,'sleep':6}[pose]
    # shadow
    if pose!='fall': e(d,(45,140,115,152),(0,0,0,55))
    # legs / shoes
    if pose=='sit':
        r(d,(48,118,78,136),DARK,8); r(d,(82,118,112,136),DARK,8)
        e(d,(42,128,72,143),SHOE); e(d,(88,128,118,143),SHOE)
    elif pose=='walk1':
        line(d,[(72,112+bob),(58,134)],DARK,11); line(d,[(88,112+bob),(102,130)],DARK,11)
        e(d,(44,130,70,143),SHOE); e(d,(94,124,120,137),SHOE)
    elif pose=='walk2':
        line(d,[(72,112+bob),(86,134)],DARK,11); line(d,[(88,112+bob),(74,128)],DARK,11)
        e(d,(74,130,100,143),SHOE); e(d,(58,122,84,135),SHOE)
    elif pose=='fall':
        line(d,[(70,108),(52,126)],DARK,11); line(d,[(90,108),(110,122)],DARK,11)
        e(d,(38,120,64,134),SHOE); e(d,(102,114,128,128),SHOE)
    else:
        r(d,(62,110+bob,78,136),DARK,6); r(d,(82,110+bob,98,136),DARK,6)
        e(d,(52,130,80,144),SHOE); e(d,(80,130,108,144),SHOE)
    # body hoodie
    r(d,(52,78+bob,108,120+bob),HOOD,16)
    r(d,(66,98+bob,94,116+bob),(105,62,230,255),8)  # pocket
    e(d,(72,84+bob,88,100+bob),LIME)  # logo dot
    # arms
    if pose=='dance':
        line(d,[(56,86+bob),(34,58)],HOOD,12); line(d,[(104,86+bob),(126,54)],HOOD,12)
        e(d,(26,48,42,64),SKIN); e(d,(118,44,134,60),SKIN)
    elif pose=='fall':
        line(d,[(56,86),(32,70)],HOOD,12); line(d,[(104,86),(128,68)],HOOD,12)
        e(d,(24,60,40,76),SKIN); e(d,(120,58,136,74),SKIN)
    elif pose=='angry':
        line(d,[(56,88),(78,104)],HOOD,12); line(d,[(104,88),(82,104)],HOOD,12)
    elif pose in ('walk1','walk2'):
        a=10 if pose=='walk1' else -10
        line(d,[(56,88+bob),(44,108-a)],HOOD,12); line(d,[(104,88+bob),(116,108+a)],HOOD,12)
        e(d,(36,102-a,52,118-a),SKIN); e(d,(108,102+a,124,118+a),SKIN)
    else:
        line(d,[(56,88+bob),(44,110+bob)],HOOD,12); line(d,[(104,88+bob),(116,110+bob)],HOOD,12)
        e(d,(36,104+bob,52,120+bob),SKIN); e(d,(108,104+bob,124,120+bob),SKIN)
    # head
    e(d,(42,18+bob,118,92+bob),SKIN)
    # hair cap + tuft
    d.pieslice([40*S,(8+bob)*S,120*S,(72+bob)*S],180,360,fill=HAIR)
    e(d,(70,4+bob,96,28+bob),HAIR); e(d,(88,2+bob,108,24+bob),HAIR)
    r(d,(42,30+bob,52,62+bob),HAIR,5); r(d,(108,30+bob,118,62+bob),HAIR,5)
    # cheeks
    e(d,(50,62+bob,66,72+bob),PINK); e(d,(94,62+bob,110,72+bob),PINK)
    # eyes / mouth by pose
    if pose=='sleep':
        line(d,[(58,56+bob),(70,56+bob)],DARK,3); line(d,[(90,56+bob),(102,56+bob)],DARK,3)
        e(d,(74,68+bob,86,76+bob),(170,90,90,255))
        d.text((112*S,18*S),'Z',fill=HOOD,anchor='mm')
    elif pose=='angry':
        line(d,[(56,46+bob),(72,52+bob)],DARK,4); line(d,[(104,46+bob),(88,52+bob)],DARK,4)
        e(d,(60,54+bob,70,64+bob),DARK); e(d,(90,54+bob,100,64+bob),DARK)
        d.arc([68*S,(66+bob)*S,92*S,(84+bob)*S],200,340,fill=DARK,width=3*S)
    elif pose=='fall':
        e(d,(58,50+bob,70,62+bob),WHITE); e(d,(90,50+bob,102,62+bob),WHITE)
        e(d,(62,54+bob,68,60+bob),DARK); e(d,(94,54+bob,100,60+bob),DARK)
        e(d,(72,66+bob,88,80+bob),(150,70,70,255))
    else:
        e(d,(59,50+bob,69,63+bob),DARK); e(d,(91,50+bob,101,63+bob),DARK)
        e(d,(62,52+bob,66,56+bob),WHITE); e(d,(94,52+bob,98,56+bob),WHITE)
        d.arc([68*S,(58+bob)*S,92*S,(80+bob)*S],15,165,fill=DARK,width=3*S)
    return im

for p in ['idle','walk1','walk2','sit','fall','dance','angry','sleep']:
    save(draw(p),f'golu-{p}.png')
# contact sheet preview (checker-ish light bg)
sheet=Image.new('RGBA',(640,320),(247,243,236,255))
for i,p in enumerate(['idle','walk1','walk2','sit','fall','dance','angry','sleep']):
    sp=Image.open(os.path.join(OUT,f'golu-{p}.png'))
    sheet.alpha_composite(sp,((i%4)*160,(i//4)*160))
sheet.save(os.path.join(OUT,'contact-sheet.png')); print('contact-sheet.png')
