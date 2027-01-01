"""Genere la version jeu a partir de l'existant : work/iron.lua (places, membres, etapes) et la V3 sans neon.
Ne modifie ni la forme, ni les couleurs, ni l'ordre. Sorties dans outputs/INGAME."""
import json, re
from pathlib import Path

import numpy as np
PLAN = 'Mark85_Plaques_Jeu'
R15 = {1:'Foot',2:'LowerLeg',3:'LowerLeg',4:'UpperLeg',5:'LowerTorso',6:'UpperTorso',7:'UpperTorso',8:'UpperArm',9:'UpperArm',10:'LowerArm',11:'Hand',12:'Head',13:'Head'}
num = lambda s: [float(x) for x in s.split(',')]
B = json.loads(Path('work/panelsV2.json').read_text())
parts = {}
for i, b in enumerate(B, 1): parts.setdefault(b['part'], []).append(i)
rows = []
for line in Path('work/iron.lua').read_text(encoding='utf-8').split('\n'):
    m = re.match(r'\{limb="([^"]+)",stage=(\d+),goal=\{([^}]*)\},.*?blocks=\{(.*)\}\},$', line)
    if m: rows.append((m[1], int(m[2]), np.array(num(m[3])), [num(x) for x in re.findall(r'\{([^{}]*)\}', m[4])]))
assert len(rows) == len(parts) == 69
head, rest = Path('outputs/Mark85_V3_SansNeon_Plaques.build').read_text().split('LP_LIST')
plan = json.loads(rest.split('LP_BUILD')[1])
blocks = [b for b in plan['MetalBlock'] if b['ID'] <= len(B)]          # sans bouton, sabliers ni Cake : ils ne servent pas ici
size = {b['ID']: b['Size'] for b in blocks}
assert sorted(size) == list(range(1, len(B) + 1))
f = lambda v: (f'{v:.5f}'.rstrip('0').rstrip('.') or '0').replace('-0', '0') if abs(v) < 5e-6 else f'{v:.5f}'.rstrip('0').rstrip('.')
out = []
for (limb, stage, goal, bl), ids in zip(rows, (parts[k] for k in sorted(parts))):
    assert len(bl) == len(ids) and all(np.allclose(b[:3], size[i], atol=1e-5) for b, i in zip(bl, ids))
    side = limb.split()[0] if ' ' in limb else ''
    wide = side + (R15[stage] if stage in R15 else '')          # membre equivalent sur un avatar R15
    out.append('{limb="%s",r15="%s",stage=%d,blocks={%s}}' % (limb, wide, stage, ','.join('{%d,%s}' % (i, ','.join(map(f, [*(goal + b[8:11]), *b[11:14]]))) for b, i in zip(bl, ids))))
src = Path('work/ingame_moteur.luau').read_text(encoding='utf-8')
assert src.count('--[[PLAN]]nil') == src.count('--[[DATA]]nil') == 1
target = Path('outputs/INGAME'); target.mkdir(parents=True, exist_ok=True)
(target / 'ARMURE_JEU.luau').write_text(src.replace('--[[PLAN]]nil', f'"{PLAN}"').replace('--[[DATA]]nil', '{\n' + ',\n'.join(out) + '\n}'), encoding='utf-8')
dump = lambda x: json.dumps(x, separators=(',', ':'), allow_nan=False)
pack = json.loads(Path('plans/Mark85_Rouge.Build').read_text().split('LP_BUILD')[1])['JetPack']
n = len(blocks) + len(pack)
(target / f'{PLAN}.Build').write_text(head + 'LP_LIST\n' + dump(dict(Total=n, Need=n, Blocks={'MetalBlock': dict(Count=len(blocks), Need=len(blocks)), 'JetPack': dict(Count=len(pack), Need=len(pack))})) + '\n\nLP_BUILD\n' + dump({'MetalBlock': blocks, 'JetPack': pack}))
print(n, 'blocs,', len(rows), 'plaques')
