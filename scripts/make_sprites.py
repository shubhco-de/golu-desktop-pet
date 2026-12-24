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

def draw(pose, hood=HOOD, accessory=None):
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
    r(d,(52,78+bob,108,120+bob),hood,16)
    r(d,(66,98+bob,94,116+bob),tuple(max(c-28,0) for c in hood[:3])+(255,),8)  # pocket
    e(d,(72,84+bob,88,100+bob),LIME)  # logo dot
    # arms
    if pose=='dance':
        line(d,[(56,86+bob),(34,58)],hood,12); line(d,[(104,86+bob),(126,54)],hood,12)
        e(d,(26,48,42,64),SKIN); e(d,(118,44,134,60),SKIN)
    elif pose=='fall':
        line(d,[(56,86),(32,70)],hood,12); line(d,[(104,86),(128,68)],hood,12)
        e(d,(24,60,40,76),SKIN); e(d,(120,58,136,74),SKIN)
    elif pose=='angry':
        line(d,[(56,88),(78,104)],hood,12); line(d,[(104,88),(82,104)],hood,12)
    elif pose in ('walk1','walk2'):
        a=10 if pose=='walk1' else -10
        line(d,[(56,88+bob),(44,108-a)],hood,12); line(d,[(104,88+bob),(116,108+a)],hood,12)
        e(d,(36,102-a,52,118-a),SKIN); e(d,(108,102+a,124,118+a),SKIN)
    else:
        line(d,[(56,88+bob),(44,110+bob)],hood,12); line(d,[(104,88+bob),(116,110+bob)],hood,12)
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
        d.text((112*S,18*S),'Z',fill=hood,anchor='mm')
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
    if accessory == 'cat':
        d.polygon([(48*S,(30+bob)*S),(54*S,(6+bob)*S),(72*S,(22+bob)*S)],fill=HAIR)
        d.polygon([(112*S,(30+bob)*S),(106*S,(6+bob)*S),(88*S,(22+bob)*S)],fill=HAIR)
        d.polygon([(54*S,(24+bob)*S),(57*S,(14+bob)*S),(66*S,(22+bob)*S)],fill=PINK)
        d.polygon([(106*S,(24+bob)*S),(103*S,(14+bob)*S),(94*S,(22+bob)*S)],fill=PINK)
    elif accessory == 'cap':
        d.pieslice([40*S,(2+bob)*S,120*S,(58+bob)*S],180,360,fill=(0,170,170,255))
        r(d,(34,26+bob,126,38+bob),(0,140,140,255),6)
    elif accessory == 'cool':
        r(d,(50,48+bob,76,64+bob),DARK,5); r(d,(84,48+bob,110,64+bob),DARK,5)
        line(d,[(76,54+bob),(84,54+bob)],DARK,4)
    elif accessory == 'party':
        d.polygon([(80*S,(0+bob)*S),(62*S,(34+bob)*S),(98*S,(34+bob)*S)],fill=(255,180,0,255))
        e(d,(72,0+bob,88,14+bob),PINK)
    return im

VARIANTS = {
    'classic': (HOOD, None),
    'lime': ((120,200,40,255), None),
    'red': ((225,55,55,255), None),
    'blue': ((45,110,235,255), None),
    'pink': ((240,110,180,255), None),
    'orange': ((245,135,30,255), None),
    'black': ((45,45,55,255), None),
    'cat': (HOOD, 'cat'),
    'cap': ((0,170,170,255), 'cap'),
    'cool': ((45,45,55,255), 'cool'),
    'party': ((160,60,220,255), 'party'),
}
for variant,(hood,accessory) in VARIANTS.items():
    for p in ['idle','walk1','walk2','sit','fall','dance','angry','sleep']:
        save(draw(p,hood,accessory),f'golu-{variant}-{p}.png')
        if variant == 'classic':
            save(draw(p,hood,accessory),f'golu-{p}.png')
# contact sheet preview (checker-ish light bg)
sheet=Image.new('RGBA',(640,320),(247,243,236,255))
for i,p in enumerate(['idle','walk1','walk2','sit','fall','dance','angry','sleep']):
    sp=Image.open(os.path.join(OUT,f'golu-{p}.png'))
    sheet.alpha_composite(sp,((i%4)*160,(i//4)*160))
sheet.save(os.path.join(OUT,'contact-sheet.png')); print('contact-sheet.png')
