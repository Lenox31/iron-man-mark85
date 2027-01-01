import json
from pathlib import Path
import xml.etree.ElementTree as ET
import numpy as np
blocks=json.loads(Path('work/panelsV2.json').read_text())
assert len(blocks)==1077 and len(set(b['part'] for b in blocks))==69
for label,key,shift in [('Plaques','position',0),('Assemblee','closed',1.1)]:
    path=Path(f'outputs/Mark85_V2_{label}.build')
    header,raw=path.read_text().split('LP_BUILD')
    data=json.loads(raw)
    ids=set()
    for kind,rows in data.items():
        for row in rows:
            i=row['ID']
            assert i not in ids
            ids.add(i)
            if i<=len(blocks):
                block=blocks[i-1]
                assert block['type']==kind
                assert np.allclose(row['Position'],np.array(block[key])+[0,shift,0],atol=1e-6)
                assert np.allclose(row['Size'],block['size'],atol=1e-6)
    assert len(ids)==json.loads(header.split('LP_LIST')[1])['Total']==1081
root=ET.parse('outputs/NANOTECH/IronMan_V2.rbxlx')
assert any(s.text==Path('work/iron.lua').read_text() for s in root.iter('ProtectedString'))
print('V2 OK')
