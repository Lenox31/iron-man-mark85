import numpy as np,json
from math import *
from PIL import Image,ImageDraw,ImageFont
V=np.array
def rot(a):
 c,s=cos(a),sin(a)
 return V([[c,0,s],[0,1,0],[-s,0,c]])
def tilt(a):
 c,s=cos(a),sin(a)
 return V([[1,0,0],[0,c,-s],[0,s,c]])
red='cb202b'; ruby='8f1424'; gold='f2b546'; dark='292f40'; steel='69768b'; glow='66ecff'
B=[]
def box(name,p,R,d,col):
 assert min(d)>=.05
 B.append(dict(name=name,type='NeonBlock' if col in [glow,'ecffff'] else 'MetalBlock',position=list(p+V([0,2,0])),rotation=R.tolist(),size=list(d),rgb=list(bytes.fromhex(col)),anchored=True,collision=False,transparency=0))
def plate(i,a,b,r,t,col,s=0,w=None,name='Coque',dx=0):
 R=rot(i*pi/6)
 box(name,R@V([dx,(a+b)/2,r]),R@tilt(atan(s)),[w or 2*(r-t*.22)*tan(pi/12)+.008,(b-a)*hypot(1,s),t],col)
for i in range(-5,7):
 plate(i,.04,2.38,.805,.11,dark)
 for a,b,r,t,c in [(0,.12,.87,.13,steel),(.11,.24,.89,.16,red),(.23,.30,.87,.11,gold),(2.32,2.45,.94,.2,ruby),(2.43,2.51,.91,.16,gold)]:
  plate(i,a,b,r,t,c,name='Collier')
 for j,(a,b,r,s) in enumerate([(.30,.75,.90,.09),(.73,1.27,.947,.09),(1.24,1.88,.994,.065),(1.85,2.34,1.007,-.055)]):
  c=gold if (i in (-2,2) and j in [1,2]) or (i==4 and j==2) else ruby if abs(i)==3 else red
  plate(i,a,b,r,.165,c,s)
  if j>0:plate(i,a-.011,a+.041,r+.085-s*(b-a)/2,.057,dark,s,w=.45,name='Joint')
 if abs(i) in [1,5]:
  for j in range(3):plate(i,1.43+j*.137,1.51+j*.137,1.096+j*.01,.07,dark,.24,.31,'Évent')
 if abs(i)==3:
  for dx in [-.125,.125]:
   plate(i,.49,1.71,1.043,.109,steel,.10,.079,'Piston',dx)
   plate(i,1.14,1.73,1.09,.12,gold,.075,.11,'Vérin',dx)
def disk(i,y,r,rad,col,name):
 R=rot(i*pi/6)
 for k in range(8):
  a=k*pi/4
  Q=V([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]])
  box(name,R@(V([0,y,r])+Q@V([0,rad,0])),R@Q,[rad*.87+.04,.078,.073],col)
for i in [-3,3]:
 disk(i,1.97,1.105,.247,dark,'Pivot')
 disk(i,1.97,1.151,.179,gold,'Pivot')
 plate(i,1.85,2.09,1.15,.122,steel,w=.24,name='Axe')
 plate(i,1.935,2.005,1.224,.055,dark,w=.145,name='Axe')
for rad,z,c in [(.288,1.013,dark),(.229,1.062,gold),(.17,1.101,glow)]:disk(0,.60,z,rad,c,'Répulseur')
plate(0,.46,.74,1.066,.117,'ecffff',w=.28,name='Répulseur')
for i in [-1,1]:
 plate(0,.94,2.24,1.087,.092,gold,.083,.073,'Nervure',i*.188)
plate(0,1.09,2.28,1.103,.11,ruby,.077,.29)
for j in range(3):plate(0,1.78+j*.127,1.84+j*.127,1.187+j*.009,.053,glow,w=.17,name='Témoin')
plate(2,1.96,2.21,1.104,.082,dark,w=.34,name='Trappe droite')
for x in [-.09,0,.09]:plate(2,2,2.16,1.159,.05,gold,w=.05,dx=x)
json.dump(B,open('work/blocks.json','w'))
P,R,D,C=[V([b[k] for b in B]) for k in ['position','rotation','size','rgb']]
P[:,1]-=3.25
print(len(B),min(np.linalg.norm(P[:,[0,2]],axis=1)-np.sum(abs(R[:,2,:])*D/2,axis=1)))
def touch(i,j):
 A,H=R[i].T,R[j].T
 N=np.vstack([A,H,np.cross(A[:,None],H).reshape(-1,3)])
 return (abs(N@(P[i]-P[j]))<=abs(N@A.T)@(D[i]/2)+abs(N@H.T)@(D[j]/2)+1e-8).all()
left=set(range(1,len(B)));stack=[0]
while stack:
 i=stack.pop()
 for j in list(left):
  if np.linalg.norm(P[i]-P[j])<1.6 and touch(i,j):left.remove(j);stack.append(j)
print('loose',left)
def view(a,b):
 Q=tilt(b)@rot(a)
 S=900
 pic=np.full((S,S,3),[19,25,37],float)
 depth=np.full((S,S),-10.)
 for p,r,d,c in zip(P,R,D,C):
  p=Q@p;r=Q@r
  m=abs(r)@d/2
  x,y=np.maximum(0,((p-m)*226+450).astype(int))[:2]
  X,Y=np.minimum(S,((p+m)*226+452).astype(int))[:2]
  v,u=np.mgrid[y:Y,x:X]/226-450/226
  L=np.stack([u-p[0],v-p[1],0*u],-1)@r
  f=np.where(abs(r[2])<1e-10,1e-10,r[2])
  near=(-L+d/2*np.sign(f))/f
  far=(-L-d/2*np.sign(f))/f
  z=near.min(2)+p[2]
  sub=depth[y:Y,x:X]
  hit=(z>sub)&(z>=far.max(2)+p[2])
  sub[hit]=z[hit]
  n=r.T*np.sign(f)[:,None]
  shade=.58+.52*np.maximum(0,n@[-.48,.65,.59])+.19*np.maximum(0,n@[.9,.2,.1])
  rgb=c*shade[:,None]+48*np.maximum(0,n@[-.38,.35,.855])[:,None]**12
  if c[1]>220:rgb[:]=c
  pic[y:Y,x:X][hit]=rgb[near.argmin(2)[hit]]
 edge=(abs(np.diff(depth,axis=0,prepend=-10))>.032)|(abs(np.diff(depth,axis=1,prepend=-10))>.032)
 pic[edge]*=.68
 return Image.fromarray(pic[::-1].clip(0,255).astype('uint8'))
out=Image.new('RGB',(1740,1020),'#131925')
out.paste(view(-.6,.33),(0,72));out.paste(view(2.15,-.52),(840,72))
draw=ImageDraw.Draw(out)
def title(x,y,t,size,color='white'):
 draw.text((x,y),t,font=ImageFont.load_default(),fill=color)
title(72,40,'AVANT-BRAS DROIT    /    01',36)
title(1280,48,'247 BLOCS    •    ÉTUDE 3D',26,'#efbb67')
title(74,939,'01    Côté coude et répulseur',28)
title(950,939,'02    Pivot latéral et ouverture du poignet',28)
out.resize((1392,816),Image.Resampling.LANCZOS).save('outputs/Apercu.png')
out.resize((696,408)).save('work/test.png')
