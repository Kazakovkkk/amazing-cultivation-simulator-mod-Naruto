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

# The mod manager looks for this exact filename at the mod root.
import struct
preview = (base/'Preview.png').read_bytes()
assert preview.startswith(b'\x89PNG\r\n\x1a\n')
assert struct.unpack('>II', preview[16:24]) == (512, 512)
assert json.loads((base/'Info.json').read_text(encoding='utf-8'))['Version'] == 3
for i in range(1, 4):
    for key in (f'NR_Eye_Sharingan_{i}', f'NR_Gaze_{i}'):
        assert key in script and defs[key].tag == 'Feature'
    assert not list(defs[f'NR_Eye_Sharingan_{i}'].iter('li'))
    assert len(defs[f'NR_Gaze_{i}'].findall('ModifierDef/Properties/li')) == 4
    assert f'skill="DamageSkill_{i}", manual="FightSkillEsoterica_{i}"' in script
print('Preview, stages and manual IDs passed')

assert '0.2.1' in json.loads((base/'Info.json').read_text(encoding='utf-8'))['DisplayName']
for key in ('NR_Eye_Mangekyo', 'NR_Gaze_4', 'NR_Grief'):
    assert key in script and defs[key].tag == 'Feature'
assert len(defs['NR_Gaze_4'].findall('ModifierDef/Properties/li')) == 4
mood = defs['NR_Grief'].findtext('ModifierDef/Moods/li')
assert defs[mood].tag == 'Mood' and int(defs[mood].findtext('Value')) < 0
for story in ('NR_Loss', 'NR_Lake', 'NR_Reflection'):
    assert story in script and defs[story].tag == 'Story'
    choices=defs[story].findall('Selections/li')
    assert len(choices)==3
    for choice in choices:
        assert choice.findtext('Display')
        assert 'GameMain:GetMod("NarutoUniverse"):Answer(me.npcObj,' in choice.findtext('OKResult')
print('Mangekyo story and mood links passed')
