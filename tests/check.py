from pathlib import Path
import json
from xml.etree import ElementTree as ET

base = Path('NarutoUniverse')
assert json.loads((base/'Info.json').read_text(encoding='utf-8'))['Name'] == base.name
defs = {}
for path in base.rglob('*.xml'):
    for node in ET.parse(path).getroot().find('List'):
        key = node.attrib['Name']
        assert key.startswith('NR_') and key not in defs, key
        defs[key] = node
assert [x.get('Level') for x in defs['NR_Ember'].find('Stages')] == ['3','6','9','12']
for node in defs.values():
    if node.tag == 'Node':
        assert defs[node.get('Gong')].tag == 'Gong'
        manual = defs[node.findtext('Esoterica')]
        assert manual.tag == 'Esoterica' and node.findtext('Level') == manual.findtext('GLevel')
        assert node.findtext('DisplayName') == manual.findtext('DisplayName')
        assert all(defs[p.text].tag == 'Node' for p in node.findall('PreUnit/li'))
    if node.tag == 'Esoterica':
        assert defs[node.findtext('Modifier')].tag == 'Modifier'
script = (base/'Scripts/NarutoUniverse.lua').read_text(encoding='utf-8')
for key in ('NR_Ember','NR_Blood_Uchiha','NR_Eye_Sharingan_1','NR_FalseBeat'):
    assert key in script and key in defs
print('JSON/XML checks passed:',len(defs),'definitions')
