import json,xml.etree.ElementTree as ET, numpy as np
from pathlib import Path
from math import *
xml=ET.parse('outputs/NANOTECH/NANOTECH_DEMO.rbxlx')
src=list(xml.iter('ProtectedString'))[-1]
text=src.text
B=json.load(open('work/panelsV2.json'))
assert len(B)==1077
stages=['Semelle','Botte','Genou','Cuisse','Bassin','Ventre','Thorax','Épaule','Dôme','Brassard','Gant','Masque','Calotte']
def fmt(vals):return '{'+','.join(f'{x:.6f}'.rstrip('0').rstrip('.') for x in vals)+'}'
lines=[]
for j in range(1,70):
 bs=[b for b in B if b['part']==j]
 n=bs[0]['name'];stage=next(i+1 for i,k in enumerate(stages) if n.startswith(k))
 pos=np.array([b['closed'] for b in bs]);mid=pos.mean(0)
 side=1 if mid[0]>0 else -1
 limb='Left ' if side==1 else 'Right '
 if stage<=4:limb+='Leg';pivot=[.53*side,1.1,0]
 elif 8<=stage<=11:limb+='Arm';pivot=[1.58*side,3.11,0]
 elif stage>=12:limb='Head';pivot=[0,4.704,0]
 else:limb='Torso';pivot=[0,3.045,0]
 goal=(mid-pivot)*[-1,1,-1]
 stand=np.mean([b['position'] for b in bs],0)*[-1,1,-1]+[0,.13,0]
 blocks=[]
 for b in bs:
  r=np.diag([-1,1,-1])@b['rotation']
  a,u,v=atan2(-r[1,2],r[2,2]),asin(np.clip(r[0,2],-1,1)),atan2(-r[0,1],r[0,0])
  if abs(cos(u))<1e-7:a=atan2(r[2,1],r[1,1]);v=0
  blocks.append(fmt([*b['size'],*(np.array(b['rgb'])/255),int(b['type']=='NeonBlock'),0,*((b['closed']-mid)*[-1,1,-1]),a,u,v]))
 lines.append('{limb="'+limb+'",stage='+str(stage)+',goal='+fmt(goal)+',stand='+fmt(stand)+',display='+fmt(mid*[-1,1,-1])+',blocks={'+','.join(blocks)+'}},')
data='local DATA = {\n'+'\n'.join(lines)+'\n}\n'
tail=text[text.index('local CONFIG'):].replace('FLIGHT = 0.7','FLIGHT = 0.8').replace('ARC = 2.5','ARC = 1.1')
tail=tail.replace('local base =','local preview = workspace:FindFirstChild("Mark85_V2_Apercu")\nif preview then preview:Destroy() end\nlocal base =')
tail=tail.replace('local function toggle(player)', '''local hidden={}
local function reveal()
 for item,alpha in pairs(hidden) do if item.Parent then item.Transparency=alpha end end
 table.clear(hidden)
end
local function conceal(c)
 for _,item in c:GetDescendants() do
  if (item:IsA("BasePart") or item:IsA("Decal")) and not item:FindFirstAncestorOfClass("Tool") then
   hidden[item]=item.Transparency
   item.Transparency=1
  end
 end
end
local function toggle(player)''').replace('humanoid.Died:Once(function()', 'local died\n\t\tdied = humanoid.Died:Once(function()\n            if wearer~=character then return end\n            reveal()').replace('if not fly(character, true) then fly(nil, false) wearer = nil end','if fly(character, true) and wearer==character and humanoid.Health>0 then conceal(character) else fly(nil, false) wearer = nil end').replace('fly(character, false)','reveal()\n        fly(character, false)')
tail+='''\ngame.Players.PlayerRemoving:Connect(function(player)
 if wearer and player.Character==wearer then
  reveal()
  for _,panel in panels do release(panel) panel.root.CFrame=panel.stand end
  wearer=nil
 end
end)\n'''
src.text='-- Iron Man Mark 85 V2 | 69 panneaux, 1077 pièces | R6\n'+data+tail
Path('work/iron.lua').write_text(src.text)
xml.write('outputs/NANOTECH/IronMan_V2.rbxlx',encoding='utf-8',xml_declaration=True)
