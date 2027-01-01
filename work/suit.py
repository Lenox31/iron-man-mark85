exec(open('work/model.py').read().split('for i in range(-5')[0])
from pathlib import Path
import collections
def spin(a):
 c,s=cos(a),sin(a)
 return V([[c,-s,0],[s,c,0],[0,0,1]])
parts=[]
def add(x,y,z,w,h,d,c,a=0):
 box(label,origin+Q@V([x,y,z])-V([0,2,0]),Q@spin(a),[w,h,d],c)
 B[-1]['closed']=list(center+Q@V([x,y,z]))
 B[-1]['part']=len(parts)
def line(x,y,u,v,c,t=.055,z=.092):
 add((x+u)/2,(y+v)/2,z,hypot(x-u,y-v)+.025,t,.056,c,atan2(v-y,u-x))
def panel(kind,side,X,Y,x,y,W,H,dep,k):
 global origin,Q,center,label
 label=kind+str(side)+'/'+str(k)
 parts.append(label)
 Q=rot(k*pi/2)
 w=W if k%2==0 else dep
 h=H
 center=V([x,y,0])+Q@V([0,0,(dep if k%2==0 else W)/2+.05])
 origin=V([X,Y,0])+Q@V([0,0,(dep if k%2==0 else W)/2+.78])
 add(0,0,0,w,h,.15,ruby if k==2 else red)
 add(0,-h*.5+.03,.055,w-.02,.06,.05,dark)
 if k==2:
  for i in [-1,1]:
   line(0,-h*.27,i*w*.45,h*.13,gold)
   line(0,-h*.14,i*w*.45,h*.26,steel)
  add(0,.05,.101,.14,h*.57,.07,dark)
  add(0,.05,.15,.057,h*.29,.05,glow)
 elif k%2:
  add(0,.04,.055,w*.68,h*.55,.077,ruby)
  for i in [-1,1]:line(i*w*.41,-h*.33,i*w*.27,h*.42,gold)
  for j in [-1,0,1]:add(0,.03+j*h*.145,.111,w*.37,.05,.05,dark,-.12)
 elif kind=='Casque':
  add(0,.048,.075,w*.97,.46,.095,dark)
  add(0,.04,.13,w*.81,.095,.06,glow)
  for i in [-1,1]:
   line(i*.13,-.39,i*.45,-.18,gold,.113)
   line(i*.45,-.18,i*.6,.18,gold,.086)
   line(i*.08,.31,i*.51,.36,steel)
  add(0,-.294,.096,.27,.25,.1,dark)
  for i in [-1,0,1]:add(i*.076,-.294,.17,.05,.16,.05,steel)
 elif kind=='Plastron':
  for i in [-1,1]:
   for j,c in enumerate([gold,ruby,steel]):
    line(i*.16,.04-j*.12,i*.92,.35-j*.12,c,.095)
   line(i*.42,-.34,i*.91,-.12,gold)
  for j,c in enumerate([dark,gold,glow]):
   add(0,0,.115+j*.046,.46-j*.104,.46-j*.104,.093,c,pi/4)
  add(0,0,.27,.105,.105,.05,'ecffff',pi/4)
 elif kind=='Gant':
  for j,c in enumerate([dark,gold,glow]):
   add(0,0,.07+j*.048,.34-j*.088,.34-j*.088,.078,c,pi/4)
  for i in [-1,1]:line(i*.31,-.17,i*.39,.17,steel)
 else:
  for i in [-1,1]:
   line(i*w*.14,-h*.29,i*w*.43,h*.19,gold,.077)
   line(i*w*.14,-h*.29,0,-h*.29,gold,.061)
   if kind in ['Cuisse','Épaule','Ceinture']:add(i*w*.394,h*.255,.056,w*.18,h*.39,.084,gold,-i*.17)
  if kind=='Avant-bras':
   for i in [-1,1]:line(i*.21,-.19,i*.31,.31,steel,.063,.133)
   for j in range(3):add(0,.07+j*.094,.078,.22,.05,.062,glow)
  elif kind=='Botte':
   add(0,-.037,.16,w*.96,.235,.29,ruby)
   add(0,-.12,.296,w*.89,.072,.062,steel)
  else:
   add(0,.124,.066,w*.46,.14,.087,ruby)
   add(0,.122,.125,w*.31,.055,.05,glow if kind in ['Ceinture','Épaule'] else steel)
def band(*args):
 for k in range(4):panel(*args,k)
for s in [-1,1]:
 for n,y,a,h in [('Botte',.63,.24,.42),('Tibia',1.72,.82,.695),('Cuisse',2.94,1.58,.775)]:
  band(n,s,s*1.93,y,s*.55,a,.98,h,1.03)
 for n,y,a,h in [('Gant',4,2.25,.44),('Avant-bras',5.17,2.9,.8),('Épaule',6.55,3.63,.62)]:
  band(n,s,s*4.38,y,s*1.62,a,1.015,h,1.04)
for n,y,a,h in [('Ceinture',4,2.23,.39),('Abdomen',5.09,2.76,.61),('Plastron',6.46,3.52,.83)]:
 band(n,0,0,y,0,a,2.04,h,1.05)
band('Casque',0,0,8.15,0,4.55,1.29,.99,1.13)
label='Calotte';parts.append(label);Q=tilt(-pi/2);origin=V([0,9.37,0]);center=V([0,5.095,0])
add(0,0,0,1.34,1.17,.102,red)
for i in [-1,1]:add(.38*i,0,.06,.07,1.14,.056,gold)
print(len(parts),len(B))
def vec(v):return np.round(v,6).tolist()
data=collections.defaultdict(list)
bounds={}
for j,b in enumerate(B,1):
 r=V(b['rotation']);p=V(b['position']);d=V(b['size'])
 a=atan2(-r[1,2],r[2,2]);u=asin(np.clip(r[0,2],-1,1));v=atan2(-r[0,1],r[0,0])
 if abs(cos(u))<1e-7:a=atan2(r[2,1],r[1,1]);v=0
 assert np.allclose(tilt(a)@rot(u)@spin(v),r)
 data[b['type']].append(dict(ID=j,Position=vec(p),Rotation=vec(np.degrees([a,u,v])),Color=vec(V(b['rgb'])/255),Size=vec(d),Anchored=True,ShowShadow=True,CanCollide=False,Massless=True,Transparency=0))
 m=abs(r)@d/2
 lo,hi=bounds.get(b['part'],(p-m,p+m));bounds[b['part']]=np.minimum(lo,p-m),np.maximum(hi,p+m)
for i,(l,h) in bounds.items():
 for j,(L,H) in bounds.items():
  if i<j:assert max(np.maximum(l-H,L-h))>.15,(parts[i-1],parts[j-1])
for j,k in enumerate(['Button','Delay','Delay','Cake']):
 data[k].append(dict(ID=len(B)+j+1,Position=[8,1.5,3*j-4.5],Rotation=[0,0,0],Anchored=True,CanCollide=True,ShowShadow=True,Massless=False))
N=len(B)+4
meta=dict(Total=N,Need=N,Blocks={k:dict(Count=len(v),Need=len(v)) for k,v in data.items()})
print(meta)
f=Path('outputs/Aurore.build')
dump=lambda x:json.dumps(x,separators=(',',':'),allow_nan=False)
f.write_text('LP_META\nGame: Build A Boat For Treasure\nFormat Version: 1\nCodec Version: 2.0\n\nLP_LIST\n'+dump(meta)+'\n\nLP_BUILD\n'+dump(data))
json.dump(B,open('work/panels.json','w'))
