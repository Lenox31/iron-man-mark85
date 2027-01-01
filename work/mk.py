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
red='a30c15';ruby='790613';gold='f5c670';dark='301b27';silver='e3e1da';glow='a6f6ff';white='ecffff'
def obj(x,y,w,h,c,z=0,a=0,b=0,t=.06):
 # face units, front surface
 M=Q@spin(a)@rot(b)
 pos=V([x,y,z])
 box(label,origin+Q@pos-V([0,2,0]),M,[max(.05,w),max(.05,h),t],c)
 B[-1].update(part=len(parts),closed=list(center+Q@pos))
 if c in [white,glow]:B[-1]['type']='NeonBlock'
def ln(points,c,z=.08,t=.05,d=.06):
 for (x,y),(u,v) in zip(points,points[1:]):
  obj((x+u)/2,(y+v)/2,hypot(x-u,y-v)+.025,t,c,z,atan2(v-y,u-x),t=d)
def fill(points,c,z=.045,d=.08):
 ys=[p[1] for p in points];n=max(1,int((max(ys)-min(ys))/.05));h=(max(ys)-min(ys))/n
 for j in range(n):
  y=min(ys)+(j+.5)*h
  xs=sorted(x+(u-x)*(y-v)/(w-v) for (x,v),(u,w) in zip(points,points[1:]+points[:1]) if min(v,w)<=y<max(v,w))
  for l,r in zip(xs[::2],xs[1::2]):obj((l+r)/2,y,r-l,h+.002,c,z,t=d)
def mirror(p,s):return [(x*s,y) for x,y in p]
def face():
 # projected faceplate traced in the 480px wide frame
 def tr(p,s):return [((x-250)*s/132,(418-y)/138) for x,y in p]
 fill([(-.52,.47),(-.39,.56),(0,.585),(.39,.56),(.52,.47),(.55,.14),(.48,-.32),(.28,-.56),(-.28,-.56),(-.48,-.32),(-.55,.14)],red,-.023,.145)
 for s in [-1,1]:
  def f(p,c,z):fill(tr(p,s),c,z,.085)
  def l(p,c,z,t=.05):ln(tr(p,s),c,z,t,.07)
  f([(250,373),(262,373),(270,347),(309,351),(314,400),(309,424),(291,444),(282,475),(250,475)],gold,.055)
  l([(250,373),(262,373),(270,349),(307,353)],gold,.074)
  l([(310,355),(314,407),(308,422),(289,444),(282,474)],gold,.075)
  l([(266,411),(304,404)],dark,.112,.084)
  l([(270,412),(299,407)],white,.157,.052)
  l([(250,474),(278,474),(284,484)],dark,.103)
  l([(250,480),(275,480),(282,489)],gold,.133)
  l([(289,473),(296,452),(304,447)],'191c28',.061,.077)
  l([(282,494),(302,476),(315,449)],ruby,.043,.09)
 obj(0,-.55,.369,.105,ruby,.06,t=.108)
def detail(kind,s):
 def m(p):return mirror(p,s)
 def L(p,c,z=.082,t=.05):ln(m(p),c,z,t,.076)
 def F(p,c,z=.047):fill(m(p),c,z,.09)
 if kind=='Thorax':
  F([(.31,-.34),(.42,-.15),(1,-.03),(.67,-.29),(.53,-.36)],gold)
  L([(.43,-.17),(.97,-.055)],gold)
  L([(.38,-.29),(.45,-.17)],silver,.087,.11)
  L([(.414,-.265),(.45,-.20)],glow,.14)
  L([(.17,.33),(.33,.518),(.58,.51)],ruby,.056)
  L([(.53,-.351),(.7,-.242),(.775,-.113)],gold,.065)
  L([(.552,.49),(.756,.602),(.939,.506)],gold,.01,.095)
  L([(.598,.516),(.691,.564)],glow,.066)
  if s==1:
   for scale,col,z in [(1,dark,.061),(.82,glow,.113)]:
    p=[(x*scale,.086+y*scale) for x,y in [(-.236,.134),(-.19,.18),(.19,.18),(.236,.134),(.042,-.18),(-.042,-.18)]]
    fill(p,col,z,.083);ln(p+[p[0]],col,z,.05,.06)
   L([(-.125,.164),(.125,.164),(0,-.023),(-.125,.164)],white,.159)
 elif kind=='Ventre':
  for j in range(3):
   y=.168-j*.148
   L([(0,y-.09),(.31,y-.09),(.61,y+.112),(.99,y+.339)],ruby,.047,.125)
   L([(0,y-.095),(.311,y-.095)],'630814',.089)
   L([(.318,y-.091),(.628,y+.11),(.977,y+.345)],silver,.109)
 elif kind=='Bassin':
  F([(.628,-.14),(.56,-.01),(.608,.215),(.99,.53),(.81,.248),(.94,.163),(.967,-.068)],gold)
  L([(.61,.176),(.97,.49)],gold,.059,.079)
  L([(.63,-.117),(.57,-.006),(.618,.18)],gold,.061)
  L([(.655,.09),(.693,-.012)],glow,.113)
 elif kind=='Épaule':
  L([(-.457,.373),(-.18,.482),(.29,.48),(.454,.43)],ruby,.06,.073)
  L([(-.464,.122),(-.247,.182),(-.057,.132),(.18,.013),(.45,-.05)],silver)
  F([(.227,.008),(.469,-.059),(.49,-.482),(.077,-.479),(.212,-.294)],gold)
  L([(.226,.003),(.19,-.284),(.084,-.444)],gold,.055,.061)
  L([(-.462,-.232),(-.371,-.418),(-.114,-.49),(.156,-.47)],silver)
 elif kind=='Brassard':
  L([(-.465,.352),(-.186,.248),(-.059,.117),(.026,-.156),(.048,-.36)],silver)
  L([(.46,.382),(.203,.331),(.083,.012),(.048,-.36)],gold,.084,.063)
  L([(.46,-.026),(.296,-.106),(.19,-.38)],ruby,.061,.064)
 elif kind=='Gant':
  for j in range(4):obj((j-1.5)*.212,0,.194,.188,ruby,.069,t=.092)
  obj(.307*s,0,.145,.096,gold,.128)
  obj(0,-.076,.93,.079,steel,-.484,t=1.09)
  for j,c in enumerate([dark,gold,glow,white]):
   obj(0,-.108-j*.031,.422-j*.097,.059,c,-.488,t=.422-j*.097)
 elif kind=='Cuisse':
  F([(.304,.49),(.47,.52),(.481,.115),(.32,.021),(.241,.166)],gold)
  F([(.314,-.052),(.47,.054),(.465,-.315),(.29,-.36)],gold)
  L([(-.245,-.514),(-.245,-.238),(-.125,-.16),(.179,-.135),(.482,.159)],silver)
  L([(.298,-.335),(.298,-.074),(.45,.065)],gold,.066)
  L([(.306,.065),(.254,.163),(.307,.46)],gold,.058)
  L([(.37,.438),(.343,.295)],glow,.108)
 elif kind=='Genou':
  L([(-.24,.148),(-.228,-.079),(.105,-.121),(.269,-.064),(.477,.163)],silver)
  L([(-.46,.125),(-.26,-.136),(.093,-.17),(.296,-.112),(.47,.087)],ruby,.044,.08)
 elif kind=='Botte':
  L([(-.466,.114),(-.163,-.14),(.207,-.127),(.457,.137)],silver)
  obj(0,-.312,.94,.13,ruby,.067,t=.212)
  obj(0,-.368,.955,.064,dark,.104,t=.245)
def band(kind,s,X,Y,x,y,W,H,D):
 global Q,center,origin,label
 for k in range(4):
  label=kind+str(s)+'/'+str(k);parts.append(label)
  Q=rot(k*pi/2); w=W if k%2==0 else D
  center=V([x,y,0])+Q@V([0,0,(D if k%2==0 else W)/2+.042])
  origin=V([X,Y,0])+Q@V([0,0,(D if k%2==0 else W)/2+.875])
  head=kind=='Masque'
  if head and k==0:
   face()
   for i in [-1,1]:
    obj(i*.517,-.077,.152,.625,ruby,-.038,b=i*.87,t=.105)
    obj(i*.455,.427,.185,.154,red,-.038,-i*.45,b=i*.59,t=.103)
   continue
  edge=.205 if head else min(.129,w*.13)
  a=.78 if head else .57
  obj(0,0,w-2*edge+.031,H,red if kind!='Ventre' else ruby,0,t=.108)
  for i in [-1,1]:
   obj(i*(w-edge)/2,0,edge/cos(a)+.022,H*(.74 if head else .968),red,-edge*tan(a)/2,b=i*a,t=.109)
  if k==0:
   for i in ([s] if s else [1,-1]):detail(kind,i)
  elif k==2:
   if kind in ['Thorax','Ventre','Bassin']:
    for i in [-1,1]:ln([(i*.09,-H*.392),(i*w*.356,H*.166),(i*w*.399,H*.362)],ruby,.072,.118,.089)
    obj(0,0,.115,H*.86,steel,.067,t=.083)
   elif H>.32:
    for i in [-1,1]:ln([(0,-H*.28),(i*w*.368,H*.06)],ruby,.054,.096)
    if kind=='Brassard':obj(0,-.183,.192,.192,glow,.127,pi/4,t=.113)
  elif head:
   for j,c in enumerate([ruby,steel,ruby]):obj(0,.01,.361-j*.092,.361-j*.092,c,.043+j*.037,pi/4,t=.086)
  elif H>.4:
   ln([(-w*.372,-H*.185),(0,-H*.24),(w*.38,H*.08)],gold if kind in ['Épaule','Cuisse','Bassin'] else silver,.046)
   for j in range(2):obj(.01,.055+j*.08,.37,.05,ruby,.06,.17,t=.081)
for s in [-1,1]:
 for n,y,a,h in [('Botte',.72,.38,.746),('Genou',1.82,.956,.394),('Cuisse',2.99,1.687,1.07)]:
  band(n,s,s*1.89,y,s*.53,a,1.03,h,1.05)
 for n,y,a,h in [('Gant',4.26,2.218,.218),('Brassard',5.31,2.714,.786),('Épaule',6.82,3.616,1.02)]:
  band(n,s,s*4.44,y,s*1.58,a,1.03,h,1.04)
for n,y,a,h in [('Bassin',4.16,2.364,.44),('Ventre',5.42,2.801,.45),('Thorax',6.99,3.386,1.096)]:
 band(n,0,0,y,0,a,2.094,h,1.06)
band('Masque',0,0,8.74,0,4.59,1.08,1.025,1.065)
for s in [-1,1]:
 for top in [True,False]:
  label=('Dôme' if top else 'Semelle')+str(s);parts.append(label)
  Q=tilt(-pi/2 if top else pi/2)
  origin=V([s*(4.44 if top else 1.89),8.09 if top else .13,0])
  center=V([s*(1.58 if top else .53),4.134 if top else .008,0])
  if top:
   obj(0,0,.68,1.05,red,0,t=.092)
   for i in [-1,1]:
    obj(i*.427,0,.219,1.03,red,-.038,b=i*.38,t=.103)
   obj(0,-.045,.596,.825,ruby,.045,t=.071)
   obj(0,-.113,.493,.654,red,.074,t=.052)
  else:
   obj(0,0,1.012,1.148,dark,0,t=.085)
   for j in [-1,0,1]:obj(0,j*.28,.79,.146,steel,.052,t=.071)
label='Calotte';parts.append(label);Q=tilt(-pi/2);origin=V([0,10.05,0]);center=V([0,5.151,0])
obj(0,0,.74,.91,red,0,t=.115)
obj(0,0,.596,.756,red,.049,t=.066)
for i in [-1,1]:
 obj(.457*i,0,.213,.905,red,-.039,b=i*.438,t=.127)
 obj(0,.496*i,.746,.177,ruby,-.02,a=pi/2,t=.109) if False else obj(0,.496*i,.745,.151,ruby,-.022,t=.104)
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
  if i<j:assert max(np.maximum(l-H,L-h))>.10,(parts[i-1],parts[j-1])
for j,k in enumerate(['Button','Delay','Delay','Cake']):
 data[k].append(dict(ID=len(B)+j+1,Position=[8,1.5,3*j-4.5],Rotation=[0,0,0],Anchored=True,CanCollide=True,ShowShadow=True,Massless=False))
N=len(B)+4
meta=dict(Total=N,Need=N,Blocks={k:dict(Count=len(v),Need=len(v)) for k,v in data.items()})
print(meta)
f=Path('outputs/Mark85_Plaques.build')
dump=lambda x:json.dumps(x,separators=(',',':'),allow_nan=False)
f.write_text('LP_META\nGame: Build A Boat For Treasure\nFormat Version: 1\nCodec Version: 2.0\n\nLP_LIST\n'+dump(meta)+'\n\nLP_BUILD\n'+dump(data))
json.dump(B,open('work/panels.json','w'))

second=Path('outputs/Mark85_Assemblee.build')
for category,rows in data.items():
 for row in rows:
  if row['ID']<=len(B):
   row['Position']=vec(V(B[row['ID']-1]['closed'])+[0,1.1,0])
second.write_text(f.read_text().split('LP_BUILD')[0]+'LP_BUILD\n'+dump(data))
