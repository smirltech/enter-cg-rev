import random,math,json
W,H=1200,1100
def svg(n,defs,body): open(n+'.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}"><defs>{defs}</defs>{body}</svg>')
def lin(i,*s,x=0,y=1): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x}" y2="{y}">'+''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in s)+'</linearGradient>'
def rad(i,*s): return f'<radialGradient id="{i}">'+''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o,c,a in s)+'</radialGradient>'
def ridge(seed,base,amp,fill,rough=.5,step=8,extra=''):
  r=random.Random(seed);ph=[(r.uniform(.002,.02),r.uniform(0,6.3)) for _ in range(7)]
  pts=[]
  for x in range(-10,W+20,step):
    y=base-sum(amp*(.006/f)**rough*math.sin(x*f+p) for f,p in ph)/4
    pts.append(f'{x},{y:.1f}')
  return f'<polygon points="-10,{H+10} {" ".join(pts)} {W+20},{H+10}" fill="{fill}" {extra}/>'
def peaks(seed,base,hi,n,fill,snow=None,shade=None):
  r=random.Random(seed);o='';xs=[(i+.5)*W/n+r.uniform(-50,50) for i in range(n)];r.shuffle(xs)
  for x in xs:
    h=hi*r.uniform(.6,1);w=h*r.uniform(1.0,1.35);t=base-h
    def edge(x0,y0,x1,y1,k):
      return [(x0+(x1-x0)*i/k+(r.uniform(-9,9) if 0<i<k else 0),y0+(y1-y0)*i/k+(r.uniform(-7,7) if 0<i<k else 0)) for i in range(k+1)]
    L=edge(x-w,base,x,t,9);R=edge(x,t,x+w,base,9);M=edge(x,t,x+w*.1,base,9)
    P=lambda q:' '.join(f'{a:.0f},{b:.0f}' for a,b in q)
    o+=f'<polygon points="{P(L+R[1:])}" fill="{fill}"/>'
    if shade:o+=f'<polygon points="{P(M+R[::-1])}" fill="{shade}"/>'
    if snow:
      s=.34
      z=[(x-w*s,t+h*s),(x-w*s*.55,t+h*s*.8),(x-w*s*.3,t+h*s*1.15),(x+w*.02,t+h*s*.85),(x+w*s*.35,t+h*s*1.2),(x+w*s*.6,t+h*s*.85),(x+w*s,t+h*s)]
      o+=f'<polygon points="{P([(x,t)]+z)}" fill="{snow}"/><polygon points="{P([(x,t)]+z[3:])}" fill="#b9d0ea"/>'
  return o
def cloud(x,y,s,c='#fff',o=.95):
  b=[(0,0,60),(55,-28,48),(105,-8,55),(-52,8,40),(160,10,36)]
  return f'<g transform="translate({x} {y}) scale({s})" fill="{c}" opacity="{o}">'+''.join(f'<circle cx="{a}" cy="{d}" r="{r}"/>' for a,d,r in b)+'<rect x="-92" y="6" width="288" height="42" rx="21"/></g>'
def acacia(x,y,s,c):
  r=random.Random(int(x))
  g=f'<g transform="translate({x} {y}) scale({s})"><path d="M-9 0C-4-60-10-110-4-150C-30-190-70-200-105-215L-98-222C-60-208-20-200 2-172C14-205 50-220 92-232L96-224C52-208 22-188 10-150C6-100 10-50 14 0Z" fill="{c}"/>'
  for cx,cy,rx,ry in [(-95,-232,88,24),(0,-256,105,30),(95,-242,92,25),(-30,-280,80,22),(50,-276,70,20)]: g+=f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{c}"/>'
  for _ in range(46): g+=f'<circle cx="{r.uniform(-140,145):.0f}" cy="{r.uniform(-272,-226):.0f}" r="{r.uniform(8,16):.0f}" fill="{c}"/>'
  return g+'</g>'
def grass(seed,y,c,h,n=420):
  r=random.Random(seed);d=''
  for _ in range(n):
    x=r.uniform(0,W);k=r.uniform(.4,1)*h;b=r.uniform(-14,14);d+=f'M{x-3:.0f} {y}Q{x+b/2:.0f} {y-k*.6:.0f} {x+b:.0f} {y-k:.0f}Q{x+b/2+3:.0f} {y-k*.5:.0f} {x+3:.0f} {y}Z'
  return f'<path d="{d}" fill="{c}"/>'
# --- savane
birds=''.join(f'<path transform="translate({x} {y}) scale({s})" d="M-22-6Q-10-16 0 0Q10-16 22-6Q10-9 0 7Q-10-9-22-6Z" fill="#5a1f2b"/>' for x,y,s in [(430,190,1),(480,165,.8),(395,160,.7),(760,230,.9),(810,212,.7)])
svg('savanna',lin('s',(0,'#5b2a6e'),(.18,'#b23a5c'),(.36,'#f0703a'),(.52,'#ffc35a'))+rad('g',(0,'#fff3b8',1),(.35,'#ffd978',.55),(1,'#ffb44a',0))+lin('q',(0,'#a8501f'),(1,'#4a1d10')),
 f'<rect width="{W}" height="{H}" fill="url(#s)"/><circle cx="600" cy="420" r="420" fill="url(#g)"/><circle cx="600" cy="420" r="92" fill="#fff0b0"/>'
 +''.join(f'<rect x="{x}" y="{y}" width="{w}" height="9" rx="4.5" fill="#ffd08a" opacity=".55"/>' for x,y,w in [(260,300,260),(330,318,150),(700,270,240),(660,352,330),(210,385,220),(820,402,200)])
 +birds+ridge(3,500,34,'#c4563a',extra='opacity=".75"')+ridge(8,535,24,'#9c3d2c')+acacia(860,560,.55,'#6b2420')+acacia(560,552,.38,'#7d2c24')+ridge(5,572,12,'url(#q)')
 +grass(1,600,'#7a3016',34)+acacia(345,690,1.12,'#33100f')+grass(2,720,'#5a2111',56)+grass(4,860,'#401509',80)+f'<rect y="850" width="{W}" height="250" fill="#401509"/>')
# --- plage
def palm(x,y,s,flip=1):
  g=f'<g transform="translate({x} {y}) scale({s*flip} {s})"><path d="M-16 0C0-120 30-230 92-330L112-322C62-220 34-120 24 0Z" fill="#8a5a2c"/>'
  for i in range(12): t=i/12; g+=f'<path d="M{-14+t*t*100+t*6:.0f} {-t*325:.0f}l{26-t*6:.0f} -6" stroke="#6b421d" stroke-width="5"/>'
  for a,l in [(-172,190),(-145,200),(-112,170),(-70,170),(-35,200),(-8,200),(20,170),(160,160)]:
    c='#2f9a45' if a%2 else '#227a38'
    g+=f'<g transform="translate(102 -330) rotate({a})"><path d="M0 0Q{l*.5:.0f} {-46 if a>-90 else 46} {l} {20 if a>-90 else -20}Q{l*.5:.0f} {-8 if a>-90 else 8} 0 0Z" fill="{c}"/><path d="M0 0Q{l*.5:.0f} {-27 if a>-90 else 27} {l} {20 if a>-90 else -20}" stroke="#16602a" stroke-width="3" fill="none"/></g>'
  return g+'<circle cx="92" cy="-318" r="13" fill="#5d3414"/><circle cx="114" cy="-314" r="13" fill="#6f4019"/></g>'
def wave(y,a,c,o,seed):
  p=f'M0 {y}'
  for x in range(0,W,80): p+=f'q20 {-a} 40 0t40 0'
  return f'<path d="{p}V{H}H0Z" fill="{c}" opacity="{o}"/>'
svg('beach',lin('s',(0,'#1e8fe0'),(.48,'#b9ecff'))+lin('m',(0,'#0d7fb8'),(1,'#39d0cf'))+lin('d',(0,'#ffe9b0'),(1,'#e9bd70'))+rad('g',(0,'#fffbe0',1),(.3,'#fff6c0',.6),(1,'#fff',0)),
 f'<rect width="{W}" height="{H}" fill="url(#s)"/><circle cx="850" cy="150" r="230" fill="url(#g)"/><circle cx="850" cy="150" r="58" fill="#fffbe2"/>'
 +cloud(330,185,1)+cloud(640,300,.62,o=.85)+cloud(930,345,.5,o=.8)
 +f'<path d="M700 520Q800 430 900 470Q970 440 1040 520Z" fill="#4f9f87"/><path d="M760 520Q830 470 920 500Q980 490 1010 520Z" fill="#3a8570"/>'
 +f'<rect y="515" width="{W}" height="600" fill="url(#m)"/>'+wave(560,7,'#fff',.14,1)+wave(600,9,'#7fe9e2',.35,2)+wave(650,11,'#a7f5ea',.45,3)
 +f'<path d="M540 512l0-62l44 62Z" fill="#fff"/><path d="M534 512l0-50l-26 50Z" fill="#ff6b4a"/><path d="M500 516h92l-16 18h-62Z" fill="#7a3a1c"/>'
 +f'<path d="M0 690Q300 640 620 700T1200 680V1100H0Z" fill="#fff" opacity=".8"/><path d="M0 706Q300 656 620 716T1200 696V1100H0Z" fill="url(#d)"/>'
 +palm(290,800,1.1)+palm(930,780,1,-1))
# --- nuit
r=random.Random(4);stars=''.join(f'<circle cx="{r.uniform(0,W):.0f}" cy="{r.uniform(0,480):.0f}" r="{r.choice([1.2,1.6,2,2.8]):.1f}" fill="#fff" opacity="{r.uniform(.4,1):.2f}"/>' for _ in range(210))
def city(seed,base,lo,hi,c,win,pr,ws):
  r=random.Random(seed);x=-10;o=''
  while x<W:
    w=r.randint(*ws);h=r.randint(lo,hi);o+=f'<rect x="{x}" y="{base-h}" width="{w}" height="{h+600}" fill="{c}"/>'
    if r.random()<.3:o+=f'<rect x="{x+w/2-2}" y="{base-h-34}" width="4" height="36" fill="{c}"/><circle cx="{x+w/2}" cy="{base-h-36}" r="4" fill="#ff5a5a"/>'
    for yy in range(base-h+14,base+330,22):
      for xx in range(x+10,x+w-12,18):
        if r.random()<pr:o+=f'<rect x="{xx}" y="{yy}" width="9" height="12" fill="{r.choice(win)}"/>'
    x+=w+r.randint(0,8)
  return o
svg('night',lin('s',(0,'#0a1036'),(.3,'#26246b'),(.5,'#7a3c8f'),(.62,'#d9698a'))+rad('g',(0,'#fdf6d8',.75),(1,'#fdf6d8',0)),
 f'<rect width="{W}" height="{H}" fill="url(#s)"/>{stars}<circle cx="820" cy="170" r="190" fill="url(#g)"/><circle cx="820" cy="170" r="66" fill="#fdf3cf"/><circle cx="800" cy="150" r="13" fill="#e6d8a6"/><circle cx="842" cy="186" r="18" fill="#e6d8a6"/><circle cx="826" cy="135" r="8" fill="#e6d8a6"/>'
 +city(11,545,60,190,'#4b2b72',['#ffb9a0'],.16,(50,90))+city(5,580,50,210,'#2c1d55',['#ffd36b','#ffe9a8'],.3,(64,110))+city(9,690,40,190,'#151238',['#ffd36b','#fff2c0','#7fe0ff'],.34,(90,150)))
# --- montagnes
def fir(x,y,s,c):
  return f'<g transform="translate({x:.0f} {y:.0f}) scale({s:.2f})" fill="{c}"><rect x="-6" y="-20" width="12" height="24" fill="#4a2f1c"/><path d="M0-170L34-112H16L50-64H24L62-14H-62L-24-64H-50L-16-112H-34Z"/></g>'
r=random.Random(6)
firs=lambda n,y,s,c,sd:''.join(fir((i+.5)*W/n+r.uniform(-22,22),y+r.uniform(-14,14),s*r.uniform(.75,1.15),c) for i in range(n))
svg('mountains',lin('s',(0,'#3aa0ea'),(.5,'#d9f3ff'))+lin('l',(0,'#7cc9ee'),(1,'#2d86bd')),
 f'<rect width="{W}" height="{H}" fill="url(#s)"/>'+cloud(300,150,.9)+cloud(880,220,.75,o=.9)
 +peaks(2,560,230,6,'#9fb9dc',None,'#8ca8d0')+peaks(7,590,330,4,'#6d86b4','#ffffff','#566f9e')
 +ridge(12,585,26,'#4f9a5b')+firs(30,612,.36,'#2f7a48',1)+ridge(15,625,14,'#5fb255')+firs(16,690,.72,'#1f6138',2)+ridge(18,715,16,'#4a9d45')+firs(8,850,1.5,'#14502c',3)+f'<rect y="840" width="{W}" height="260" fill="#2f7d35"/>')
json.dump([dict(src=n+'.svg',dst=n+'.png',w=W,h=H) for n in ['savanna','beach','night','mountains']],open('l.json','w'))
