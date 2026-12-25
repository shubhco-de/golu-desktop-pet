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
    elif accessory == 'shubh':
        # Shubh himself: curly hair, moustache + light beard, maroon shirt buttons
        for cx,cy,cr in [(52,26,14),(66,16,16),(82,13,17),(98,16,16),(110,28,13)]:
            e(d,(cx-cr,cy-cr+bob,cx+cr,cy+cr+bob),HAIR)
        # beard along the jaw
        d.arc([52*S,(50+bob)*S,108*S,(98+bob)*S],25,155,fill=HAIR,width=4*S)
        # moustache
        e(d,(66,67+bob,80,73+bob),HAIR); e(d,(80,67+bob,94,73+bob),HAIR)
        # cover hoodie pocket/logo, this is a shirt
        r(d,(62,82+bob,98,118+bob),hood,8)
        # shirt buttons
        for by in [88,98,108]:
            e(d,(77,by+bob,83,by+6+bob),WHITE)
        # watch on left wrist (viewer right), not when arms are up
        if pose not in ('dance','fall'):
            e(d,(106,104+bob,120,118+bob),DARK)
            e(d,(110,108+bob,116,114+bob),WHITE)
    elif accessory == 'capboy':
        for cx in [56,70,84,98]:
            d.polygon([(cx*S,(24+bob)*S),((cx+7)*S,(4+bob)*S),((cx+14)*S,(24+bob)*S)],fill=HAIR)
        d.pieslice([42*S,(0+bob)*S,118*S,(52+bob)*S],180,360,fill=(30,90,220,255))
        r(d,(30,24+bob,104,36+bob),(20,70,180,255),6)
    elif accessory == 'coolboy':
        r(d,(48,46+bob,78,64+bob),DARK,5); r(d,(82,46+bob,112,64+bob),DARK,5)
        line(d,[(78,52+bob),(82,52+bob)],DARK,4)
        d.arc([58*S,(78+bob)*S,102*S,(104+bob)*S],20,160,fill=(255,200,40,255),width=4*S)
        e(d,(74,96+bob,86,108+bob),(255,200,40,255))
    elif accessory == 'bear':
        e(d,(38,2+bob,66,30+bob),(140,95,60,255)); e(d,(94,2+bob,122,30+bob),(140,95,60,255))
        e(d,(46,10+bob,58,22+bob),PINK); e(d,(102,10+bob,114,22+bob),PINK)
        e(d,(62,60+bob,98,84+bob),(245,225,200,255))
        e(d,(74,62+bob,86,72+bob),DARK)
    elif accessory == 'robot':
        line(d,[(80,16+bob),(80,-2+bob)],(150,160,175,255),5)
        e(d,(72,-12+bob,88,4+bob),(255,80,80,255))
        r(d,(40,20+bob,120,86+bob),(190,200,215,255),14)
        r(d,(52,42+bob,72,58+bob),(40,220,255,255),6); r(d,(88,42+bob,108,58+bob),(40,220,255,255),6)
        r(d,(66,70+bob,94,76+bob),DARK,3)
        e(d,(72,94+bob,88,110+bob),(255,80,80,255))
    elif accessory == 'pony':
        r(d,(104,18+bob,128,96+bob),(90,50,30,255),12)
        e(d,(96,8+bob,118,30+bob),(255,90,150,255)); e(d,(112,8+bob,134,30+bob),(255,90,150,255))
        e(d,(108,14+bob,122,28+bob),(255,160,195,255))
        d.polygon([(52*S,(104+bob)*S),(108*S,(104+bob)*S),(122*S,(132+bob)*S),(38*S,(132+bob)*S)],fill=(255,120,175,255))
    elif accessory == 'twin':
        e(d,(24,8+bob,58,42+bob),(60,35,90,255)); e(d,(102,8+bob,136,42+bob),(60,35,90,255))
        r(d,(28,34+bob,50,92+bob),(60,35,90,255),10); r(d,(110,34+bob,132,92+bob),(60,35,90,255),10)
        e(d,(34,30+bob,48,44+bob),(255,210,60,255)); e(d,(112,30+bob,126,44+bob),(255,210,60,255))
        d.polygon([(52*S,(104+bob)*S),(108*S,(104+bob)*S),(120*S,(132+bob)*S),(40*S,(132+bob)*S)],fill=(150,90,230,255))
    elif accessory == 'catgirl':
        d.polygon([(46*S,(30+bob)*S),(52*S,(2+bob)*S),(72*S,(20+bob)*S)],fill=(40,35,45,255))
        d.polygon([(114*S,(30+bob)*S),(108*S,(2+bob)*S),(88*S,(20+bob)*S)],fill=(40,35,45,255))
        d.polygon([(53*S,(23+bob)*S),(56*S,(11+bob)*S),(66*S,(20+bob)*S)],fill=PINK)
        d.polygon([(107*S,(23+bob)*S),(104*S,(11+bob)*S),(94*S,(20+bob)*S)],fill=PINK)
        r(d,(36,30+bob,52,104+bob),(40,35,45,255),8); r(d,(108,30+bob,124,104+bob),(40,35,45,255),8)
        line(d,[(104,116+bob),(132,96+bob)],(40,35,45,255),8)
    elif accessory == 'bunny':
        e(d,(48,-34+bob,68,26+bob),WHITE); e(d,(92,-34+bob,112,26+bob),WHITE)
        e(d,(54,-26+bob,62,16+bob),PINK); e(d,(98,-26+bob,106,16+bob),PINK)
        d.polygon([(52*S,(104+bob)*S),(108*S,(104+bob)*S),(120*S,(132+bob)*S),(40*S,(132+bob)*S)],fill=(255,170,210,255))
        e(d,(72,88+bob,88,104+bob),(255,90,150,255))
    elif accessory == 'star':
        r(d,(36,26+bob,52,98+bob),(200,120,40,255),8); r(d,(108,26+bob,124,98+bob),(200,120,40,255),8)
        import math as _m
        pts=[]
        for i in range(10):
            ang=-_m.pi/2+i*_m.pi/5; rad=14 if i%2==0 else 6
            pts.append(((104+rad*_m.cos(ang))*S,(24+bob+rad*_m.sin(ang))*S))
        d.polygon(pts,fill=(255,210,60,255))
        d.polygon([(52*S,(100+bob)*S),(108*S,(100+bob)*S),(124*S,(134+bob)*S),(36*S,(134+bob)*S)],fill=(70,90,230,255))
        e(d,(72,84+bob,88,100+bob),(255,210,60,255))
    elif accessory == 'panda':
        e(d,(36,0+bob,66,30+bob),DARK); e(d,(94,0+bob,124,30+bob),DARK)
        e(d,(44,34+bob,116,92+bob),WHITE)
        e(d,(54,44+bob,76,68+bob),DARK); e(d,(84,44+bob,106,68+bob),DARK)
        e(d,(61,50+bob,69,58+bob),WHITE); e(d,(91,50+bob,99,58+bob),WHITE)
        e(d,(74,66+bob,86,74+bob),DARK)
        e(d,(60,92+bob,100,124+bob),WHITE)
    elif accessory == 'frog':
        e(d,(44,-8+bob,72,20+bob),(80,190,90,255)); e(d,(88,-8+bob,116,20+bob),(80,190,90,255))
        e(d,(50,-2+bob,66,14+bob),WHITE); e(d,(94,-2+bob,110,14+bob),WHITE)
        e(d,(55,3+bob,61,9+bob),DARK); e(d,(99,3+bob,105,9+bob),DARK)
        e(d,(58,88+bob,102,122+bob),(225,250,215,255))
    elif accessory == 'penguin':
        e(d,(58,84+bob,102,126+bob),WHITE)
        d.polygon([(72*S,(62+bob)*S),(88*S,(62+bob)*S),(80*S,(72+bob)*S)],fill=(255,160,40,255))
        e(d,(56,34+bob,104,78+bob),WHITE)
        e(d,(64,46+bob,72,54+bob),DARK); e(d,(88,46+bob,96,54+bob),DARK)
    elif accessory == 'ghost':
        r(d,(38,14+bob,122,128+bob),(245,248,255,255),34)
        for gx in [46,68,90]:
            d.polygon([(gx*S,(122+bob)*S),((gx+11)*S,(140+bob)*S),((gx+22)*S,(122+bob)*S)],fill=(245,248,255,255))
        e(d,(58,50+bob,72,68+bob),DARK); e(d,(88,50+bob,102,68+bob),DARK)
        e(d,(72,76+bob,88,92+bob),DARK)
        e(d,(48,70+bob,64,80+bob),PINK); e(d,(96,70+bob,112,80+bob),PINK)
    elif accessory == 'mushroom':
        d.pieslice([28*S,(-16+bob)*S,132*S,(64+bob)*S],180,360,fill=(230,60,60,255))
        e(d,(48,2+bob,68,20+bob),WHITE); e(d,(88,-4+bob,112,16+bob),WHITE); e(d,(70,16+bob,84,28+bob),WHITE)
        r(d,(30,20+bob,130,34+bob),(200,40,40,255),7)
    elif accessory == 'fox':
        d.polygon([(44*S,(32+bob)*S),(48*S,(-4+bob)*S),(74*S,(18+bob)*S)],fill=(240,120,40,255))
        d.polygon([(116*S,(32+bob)*S),(112*S,(-4+bob)*S),(86*S,(18+bob)*S)],fill=(240,120,40,255))
        d.polygon([(52*S,(24+bob)*S),(54*S,(6+bob)*S),(67*S,(18+bob)*S)],fill=DARK)
        d.polygon([(108*S,(24+bob)*S),(106*S,(6+bob)*S),(93*S,(18+bob)*S)],fill=DARK)
        e(d,(56,62+bob,104,90+bob),WHITE)
        e(d,(74,64+bob,86,74+bob),DARK)
        d.polygon([(104*S,(108+bob)*S),(140*S,(92+bob)*S),(136*S,(126+bob)*S)],fill=(240,120,40,255))
        e(d,(126,94+bob,142,112+bob),WHITE)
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
    'shubh': ((128,32,48,255), 'shubh'),
    'capboy': ((30,90,220,255), 'capboy'),
    'coolboy': ((35,35,45,255), 'coolboy'),
    'bear': ((140,95,60,255), 'bear'),
    'robot': ((120,135,155,255), 'robot'),
    'pony': ((255,120,175,255), 'pony'),
    'twin': ((150,90,230,255), 'twin'),
    'catgirl': ((45,40,55,255), 'catgirl'),
    'bunny': ((255,170,210,255), 'bunny'),
    'star': ((70,90,230,255), 'star'),
    'panda': ((45,45,55,255), 'panda'),
    'frog': ((80,190,90,255), 'frog'),
    'penguin': ((40,50,80,255), 'penguin'),
    'ghost': ((230,238,250,255), 'ghost'),
    'mushroom': ((230,60,60,255), 'mushroom'),
    'fox': ((240,120,40,255), 'fox'),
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

# Photo pets (assets/pets/<id>.png): derive poses with gentle transforms
PHOTO_PETS = ['sprout','monster','hoodie','cloud','bot','catbot','mintbot','astro',
              'ginger','puppy','bunnypet','redpanda','mango','biscuit','pebble','snow',
              'chiku','oreo','mochi','coco','bruno','misty','kiwi','maple']
ASSETS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'pets')
for pid in PHOTO_PETS:
    src = os.path.join(ASSETS, pid + '.png')
    if not os.path.exists(src):
        print('missing photo pet', pid); continue
    base = Image.open(src).convert('RGBA').resize((440, 440), Image.LANCZOS)
    def placed(img, dy=0):
        canvas = Image.new('RGBA', (440, 440), (0, 0, 0, 0))
        canvas.alpha_composite(img, (0, dy))
        return canvas
    poses = {
        'idle': base,
        'walk1': placed(base.rotate(4, resample=Image.BICUBIC), -8),
        'walk2': placed(base.rotate(-4, resample=Image.BICUBIC), 0),
        'sit': placed(base.resize((440, 405), Image.LANCZOS), 35),
        'fall': base.rotate(180, resample=Image.BICUBIC),
        'dance': placed(base.rotate(9, resample=Image.BICUBIC), -16),
        'angry': base,
        'sleep': placed(base.rotate(7, resample=Image.BICUBIC), 10),
    }
    for pose, img in poses.items():
        save(img, f'golu-{pid}-{pose}.png')
print('photo pets done')
