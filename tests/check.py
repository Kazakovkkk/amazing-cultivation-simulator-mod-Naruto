from pathlib import Path
import json
import re
import struct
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
preview = (base/'Preview.png').read_bytes()
assert preview.startswith(b'\x89PNG\r\n\x1a\n')
assert struct.unpack('>II', preview[16:24]) == (512, 512)
assert json.loads((base/'Info.json').read_text(encoding='utf-8'))['Version'] == 31
for i in range(1, 4):
    for key in (f'NR_Eye_Sharingan_{i}', f'NR_Gaze_{i}'):
        assert key in script and defs[key].tag == 'Feature'
    assert not list(defs[f'NR_Eye_Sharingan_{i}'].iter('li'))
    assert len(defs[f'NR_Gaze_{i}'].findall('ModifierDef/Properties/li')) == 4
    assert f'skill="DamageSkill_{i}", manual="FightSkillEsoterica_{i}"' in script
print('Preview, stages and manual IDs passed')

version = json.loads((base/'Info.json').read_text(encoding='utf-8'))['DisplayName'].split()[-1]
assert version == '0.7.8' and f'log("{version} init")' in script
guides = Path('docs/proverka')
index = (guides/'README.md').read_text(encoding='utf-8')
history = ['0.1', *(f'0.2.{i}' for i in range(7)), '0.3.0', '0.4.0', '0.5.0', '0.6.0', '0.6.1', '0.6.2', '0.6.3', '0.6.4', '0.6.5', '0.6.6.1', '0.6.6.2', '0.6.6.3', '0.6.7', '0.6.8', '0.7.0', '0.7.1', '0.7.2', '0.7.3', '0.7.4', '0.7.5', '0.7.6', '0.7.7', version]
checklists = {path.name for path in guides.glob('proverka_v_*.md')}
assert {f'proverka_v_{v}.md' for v in history} <= checklists
assert set(re.findall(r'\((proverka_v_[\d.]+\.md)\)',index)) == checklists
for filename in checklists:
    body = (guides/filename).read_text(encoding='utf-8')
    number = filename[len('proverka_v_'):-3]
    assert body.startswith(f'# Проверка v{number} · '), filename
    assert all(header in body for header in ['## Что нужно', '## Что проверить', '## Что записать при ошибке']), filename
    assert body.count('- [ ] ') >= 4 and 'NarutoUniverse-' in body and 'Info.json' in body, filename
print(f'Checklists for {len(checklists)} versions and development stages are present and indexed')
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
# Release coverage for the data-driven parts of the eye and medical systems.
scripts = {f.stem: f.read_text(encoding="utf-8") for f in (base/'Scripts').glob('*.lua')}
for name, text in scripts.items():
    assert f'GameMain:NewMod("{name}")' in text
    assert all(mod in scripts or mod == '_Event' for mod in re.findall(r'GameMain:GetMod\("([^"]+)"\)',text))
features = ['NR_Eternal','NR_Bandage','NR_Transplant','NR_EyePain','NR_Gaze_Graft','NR_Gaze_5']
for key in features:
    assert defs[key].tag=='Feature' and any(key in s for s in scripts.values()), key
for prefix, stat, values in [
        ('NR_Susanoo_', 'NpcFight_ShieldConversionRate', [12,16,19,28,36]),
        ('NR_Vision_', 'VisionRadius', [-10,-15,-35,-60,-90,-95])]:
    assert prefix in scripts['NR_Iris']
    for i,expected in enumerate(values,1):
        feature=defs[f'{prefix}{i}']
        prop=feature.find(f"ModifierDef/Properties/li[@Name='{stat}']")
        assert feature.tag=='Feature' and round(float(prop.get('AddP'))*100)==expected
buffs=set(re.findall(r'buff\([nv],"(NR_\w+)"\)',scripts['NR_Duel']))
assert len(buffs)==19
for key in buffs:
    assert defs[key].tag=='Modifier' and int(defs[key].findtext('Duration'))>0
    assert defs[key].findtext('MaxStack')=='1'
for name, options in [('NR_Donate', ['left','right','both','will','cancel']),
                      ('NR_Revoke', ['revoke','cancel']),
                      ('NR_Graft', ['accept','cancel']),
                      ('NR_Fuse', ['accept','cancel'])]:
    assert defs[name].tag=='Story' and name in scripts['NR_Clinic']
    actions=[sel.findtext('OKResult') for sel in defs[name].findall('Selections/li')]
    assert actions==[f'GameMain:GetMod("NR_Clinic"):Choice(me.npcObj, "{opt}")' for opt in options]
print('Clinic choices, module names, sight penalties, timed modifiers and armor links passed')

for key in ['NR_Expecting', 'NR_MixedLine', 'NR_Growing_1', 'NR_Growing_2', 'NR_Growing_3']:
    assert defs[key].tag=='Feature' and not defs[key].findall('ModifierDef/Properties/li')
    assert key.rstrip('123') in scripts['NR_Family']
for lesson,stat,bonus in [('Watch','VisionRadius',0.05), ('Step','MoveSpeed',0.03),
                          ('Guard','NpcFight_ShieldConversionRate',0.04)]:
    key='NR_Home_'+lesson
    assert key in scripts['NR_Family'] and defs[key].tag=='Feature'
    prop,=defs[key].findall('ModifierDef/Properties/li')
    assert prop.get('Name')==stat and float(prop.get('AddP'))==bonus
print('Family stages, mixed blood and three permanent teachings passed')

for clan,prop,value in [('Hyuga','VisionRadius',0.04), ('Uzumaki','NpcLingMaxValue',0.05),
                        ('Senju','NpcFight_ShieldConversionRate',0.04)]:
    key='NR_Blood_'+clan
    item,=defs[key].findall('ModifierDef/Properties/li')
    assert key in scripts['NR_Clans'] and item.get("Name")==prop
    assert float(item.get('AddP') or item.get('BAddP'))==value
for effect,duration in {"Byakugan":16,"Sanctuary":12,"Grove":12,"Palm":5,"Chains":8,
                        "Roots":6,"Meridian":8,"EmberSeal":6,"EightGates":5,
                        "Foresight":14,"ChainForest":6}.items():
    key='NR_'+effect
    assert key in buffs and int(defs[key].findtext('Duration'))==duration
print('Three bloodlines and eleven timed clan effects passed')

element_buffs = set(re.findall(r'(?:debuff|selfBuff)="(NR_\w+)"',scripts['NR_Elements']))
expected = {"Arc":6,"EarthWall":12,"Tide":6,"Plasma":9,"Lava":6,
            "Steam":8,"Typhoon":4,"Magnet":7,"Ice":7,"Timber":12}
assert element_buffs == {"NR_"+name for name in expected}
for key in element_buffs:
    node=defs[key]
    assert node.tag=='Modifier' and node.findtext('MaxStack')=='1'
    assert int(node.findtext('Duration'))==expected[key[3:]]
    flags=[i.text for i in node.findall('SpecialFlags/li')]
    assert flags==(['FLAG_FORBID_FABAO'] if key in {'NR_Typhoon','NR_Magnet'} else [])
fx=re.findall(r'fx="(\w+)"',scripts['NR_Elements'])
assert len(set(fx)) == len(fx) == 15
for kind in fx:
    assert re.search(r'\b'+kind+r'="[0-9A-F]{6}"',scripts['NR_Art'])
    assert 'glow.'+kind in scripts['NR_Art']
print('Fifteen elemental techniques, visual bindings and ten timed modifiers passed')

assert defs['NR_Rinnegan'].tag=='Feature'
stages=re.findall(r'xp=(\d+),qi=(\d+),copy=(\d+),spell=(\d+),shield=(\d+),vision=(\d+)',scripts['NR_Rinne'])
assert len(stages)==5
for i,stage in enumerate(stages,1):
    xp,qi,copy,spell,shield,vision=map(int,stage)
    assert xp==[0,150,400,800,1400][i-1] and qi==[12,15,18,22,25][i-1]
    assert copy==[15,25,35,45,60][i-1]
    props=defs[f'NR_Rinne_{i}'].findall('ModifierDef/Properties/li')
    assert {node.get('Name'):round(100*float(node.get('BAddV') or node.get('AddP'))) for node in props}=={
        'VisionRadius':vision,'NpcFight_SpellPowerAddP':spell,'NpcFight_ShieldConversionRate':shield}
for suffix in ['Strain','Reject','Wound']:
    key='NR_Rinne'+suffix
    assert key in scripts['NR_Rinne'] and defs[key].findall('ModifierDef/Properties/li')
print('Rinnegan unlock, three temporary penalties and five passive tiers agree with the menu')

paths=scripts['NR_Paths']
assert len(re.findall(r'path="deva",name=',paths))==len(re.findall(r'path="asura",name=',paths))==4
for effect,seconds,slow in [('NR_GravityDrag',4,-0.45),('NR_GravityWell',2,-0.90)]:
    node=defs[effect]
    assert effect in paths and node.tag=='Modifier' and node.findtext('MaxStack')=='1'
    assert int(node.findtext('Duration'))==seconds
    assert float(node.find("Properties/li[@Name='MoveSpeed']").get('AddP'))==slow
assert 'NR_MechBody' in paths and defs['NR_MechBody'].tag=='Feature'
assert {item.get('Name'):float(item.get('AddP')) for item in defs['NR_MechBody'].findall('ModifierDef/Properties/li')}=={
    'MoveSpeed':0.1,'NpcFight_ShieldConversionRate':0.25}
print('Eight techniques, two gravity modifiers and the Asura body feature passed')
for path in ('human','preta'):
    techniques = re.findall(r'(\w+)=\{path="'+path+r'",name=', paths)
    assert len(techniques) == 4
    for kind in techniques:
        assert re.search(r'\b'+kind+r'="[0-9A-F]{6}"',scripts['NR_Art'])
        assert 'glow.'+kind in scripts['NR_Art']
wound=defs['NR_SoulWound']
assert 'NR_SoulWound' in scripts['NR_Souls']
assert wound.findtext('Duration')=='8' and wound.findtext('MaxStack')=='1'
assert float(wound.find("Properties/li[@Name='NpcFight_SpellPowerAddP']").get('BAddV'))==-0.15
print('Human and Preta skill bindings and temporary soul wound checked')

assert len(re.findall(r'path="animal",name=', paths)) == 4
shell = defs['NR_CrabShell']
assert shell.tag == 'Feature' and 'NR_CrabShell' in scripts['NR_Animals']
assert float(shell.find("ModifierDef/Properties/li[@Name='NpcFight_ShieldConversionRate']").get('AddP')) == 0.2
bite = defs['NR_HoundBite']
assert bite.findtext('Duration') == '3' and bite.findtext('MaxStack') == '1'
assert float(bite.find("Properties/li[@Name='MoveSpeed']").get('AddP')) == -0.3
print('Four summons, crab shield and timed bite passed')

sight = defs['NR_LinkSight']
assert sight.tag == 'Feature' and 'NR_LinkSight' in scripts['NR_Outer']
assert float(sight.find("ModifierDef/Properties/li[@Name='VisionRadius']").get('AddP')) == 0.15
assert len(re.findall(r'color="[0-9A-F]{6}",period=', scripts['NR_Outer'])) == 6
assert ET.parse("docs/outer.svg").getroot().get("viewBox") == "0 0 854 548"
print("Outer Path roles, shared sight and card checked")

personal = scripts["NR_Personal"]
order = re.findall(r'"([a-z]+)"', re.search(r'G\.order=\{([^}]+)\}', personal).group(1))
assert len(order) == len(set(order)) == 10
for key in order:
    assert re.search(r'\b'+key+r'=\{name="[^"]+",qi=\d+,cd=\d+,load=\d+', personal)
    assert key+'=' in scripts["NR_PersonalBook"] and key+'=' in scripts["NR_PersonalFX"]
    assert '`'+key+'`' in (guides/'proverka_v_0.6.6.1.md').read_text(encoding="utf-8")
for effect, seconds in [("HeavenSeal",5),("TrueSight",12),("Exposed",12),("DeepFreeze",6)]:
    modifier = defs["NR_"+effect]
    assert modifier.findtext("Duration")==str(seconds) and modifier.findtext("MaxStack")=="1"
    assert "NR_"+effect in personal
assert defs["NR_HeavenSeal"].findtext("SpecialFlags/li") == "FLAG_FORBID_SKILL"
assert ET.parse("docs/personal.svg").getroot().get("viewBox") == "0 0 840 464"
print("All ten personal gifts, visual definitions, four timed modifiers and card checked")

faint = defs["NR_RinneFaint"]
assert faint.findtext("Duration")=="10" and faint.findtext("MaxStack")=="1"
assert faint.find("Damages/li").attrib=={"Part":"Brain","Damage":"LostSoul"}
assert "NR_RinneFaint" in scripts["NR_Ring"]
assert ET.parse("docs/implant.svg").getroot().get("viewBox")=="0 0 736 566"
print("Transplant, mixed-eye card and exhaustion modifier checked")

raid = scripts['NR_Raid']
assert re.findall(r'rate=(\d+),skill=',raid) == ['50','40','15','5','1']
assert 'LeftControl+W' in script and 'NR_RaidMenu' in script
for k,seconds in [('NR_RaidIllusion',4),('NR_RaidPalm',5)]:
    assert defs[k].tag=='Modifier' and defs[k].findtext('Duration')==str(seconds)
    assert defs[k].findtext('MaxStack')=='1' and k in raid
assert float(defs['NR_RaidArmor'].find("ModifierDef/Properties/li[@Name='NpcFight_ShieldConversionRate']").get('AddP'))==.36
assert ET.parse("docs/raid.svg").getroot().get("viewBox")=="0 0 836 526"
print("Raid odds, hotkey, timed effects, Susanoo and reference card checked")

frail = defs["NR_TenseiFrail"].find("ModifierDef/Properties/li[@Name='NpcLingMaxValue']")
assert float(frail.get("AddP")) == -.5
assert "NR_Tensei" in script and "NR_Tensei" in scripts["NR_OuterBook"]
assert "v:CanResurrection()" in scripts["NR_Tensei"] and "v:Resurrection()" in scripts["NR_Tensei"]
print("Rinne Tensei menu, native calls and maximum qi modifier checked")

six = ET.parse("docs/six.svg").getroot()
assert six.get("viewBox") == "0 0 856 558"
labels = [node.text for node in six if node.tag.endswith("}text")]
for label in ("Дэва", "Асура", "Человек", "Прета", "Животные", "Нарака"):
    assert labels.count(label) == 1
assert "106,75 ци/с" in labels and "NR_Six" in scripts["NR_RinneBook"]
print("Six Paths overview and combined qi rate checked")

assert 'LeftControl+F"' in script and 'NR_MoonGate' in script
for key, prop, gain in [('NR_HeirSeal', 'NpcFight_ShieldConversionRate', '0.06'), ('NR_HeirLunar', 'VisionRadius', '0.08')]:
    assert key in scripts['NR_Heir'] and defs[key].tag == 'Feature'
    assert [li.attrib for li in defs[key].findall('ModifierDef/Properties/li')] == [{'Name': prop, 'AddP': gain}]
assert 'NR_Heir' in script and 'NR_Heir' in scripts['NR_MoonBook']
assert "NR_Shrine" in script and "NR_Shrine" in scripts["NR_ClanBook"]
assert all(k in scripts["NR_Shrine"] for k in ("LeftEye", "RightEye", "PartIsBroken", "NR_Tenseigan"))
assert [li.attrib for li in defs["NR_Tenseigan"].findall("ModifierDef/Properties/li")] == [{"Name":"VisionRadius", "AddP":"0.10"}]
print("Shrine, two physical eyes and Tenseigan vision checked")
assert "LeftAlt+Q" in script and "LeftAlt+E" in script and "NR_Lunar" in scripts["NR_Shrine"]
for count in range(10):
    cloak = defs[f"NR_LunarCloak_{count}"]
    stats = {x.get("Name"): float(x.get("AddP")) for x in cloak.findall("ModifierDef/Properties/li")}
    assert stats == {"MoveSpeed": 0.15, "NpcFight_ShieldConversionRate": count / 50}
ward = defs["NR_LunarWard"]
assert ward.findtext("Duration")=="6" and ward.findtext("MaxStack")=="1"
assert ward.find("Properties/li").attrib == {"Name":"NpcFight_ShieldConversionRate", "AddP":"0.40"}
preview = ET.parse("docs/lunar.svg").getroot()
assert preview.get("viewBox")=="0 0 792 658"
assert any("Сферы 6/9 · щит +12%" in (x.text or "") for x in preview)
print("Lunar cloak, 0 to 9 orbs, timed ward and clan card checked")
guardian = ET.parse("docs/guardian.svg").getroot()
assert guardian.get("viewBox") == "0 0 640 650"
assert len(guardian.findall(".//{*}animate")) >= 20
assert "moonGuardian" in scripts["NR_Art"] and "GuardFrame" in scripts["NR_Lunar"]
for suffix,seconds in [('Small','3'),('Pin','4')]:
    node=defs['NR_Karma'+suffix]
    assert node.findtext('Duration')==seconds and node.findtext('MaxStack')=='1'
assert "Кокуган" in Path("docs/eye-bar.svg").read_text(encoding="utf-8")
assert "KarmaRods" in scripts["NR_EyeActions"] and "NR_Karma" in scripts["NR_MoonBook"]
assert "LeftAlt+G" in script and "ClanGuard" in scripts["NR_EyeActions"]
assert "Страж" in Path("docs/eye-bar.svg").read_text(encoding="utf-8")
assert "LeftAlt+T" in script and "ClanGold" in scripts["NR_EyeActions"]
assert "LeftAlt+R" in script and "ClanWheel" in scripts["NR_EyeActions"]
assert "Вихрь" in Path("docs/eye-bar.svg").read_text(encoding="utf-8")
assert "NR_Gravity" in scripts["NR_Lunar"] and "wheelCD" in scripts["NR_Lunar"]
assert "PanelThingInfo" in scripts["NR_EyeBar"] and "m_magicbnts" in scripts["NR_EyeBar"]
assert "OnRender" in scripts["NR_EyeBar"] and "NR_EyeActions" in scripts["NR_EyeBar"]
assert ET.parse("docs/eye-bar.svg").getroot().get("viewBox")=="0 0 660 428"
assert defs['NR_MoonOrigin'].find('ModifierDef') is None
assert 'NR_MoonOrigin' not in scripts['NR_Clans']
assert 'NR_MoonOrigin' in scripts['NR_Moon'] and 'NR_MoonOrigin' in scripts['NR_Family']
tree = ET.parse("docs/moon.svg").getroot()
assert tree.get("viewBox") == "0 0 780 544"
labels = [node.text for node in tree if node.tag.endswith("}text")]
for label in ("Ооцуцуки · 100%", "Ооцуцуки 50% · Учиха", "Ооцуцуки 25% · 2 клана"):
    assert label in labels
print("Moon gate, non-combat origin marker and three-generation tree checked")

for name,text in scripts.items():
    assert not re.search(r'function\s+\w+:(Step|Load|Save|SyncLoad|SyncSave|AfterLoad|Enter|Leave|Init|BeforeInit|SetHotKey|HotKey)\(',text),name
effect=defs["NR_FalseBeat"]
assert effect.findtext("Duration")=="15" and effect.findtext("MaxStack")=="1"
assert effect.find("EffectBind/li").get("Bip")=="Dummy001"
assert 'GetModifierStack("NR_FalseBeat")' in script
for file in [Path("README.md"), *Path("docs").rglob("*.md")]:
    for line in file.read_text(encoding="utf-8").splitlines():
        if "консол" in line.lower():
            assert not re.search(r"Ctrl \+ F(?!\d)",line),file
print("ACS reserved callbacks, developer console and False Beat indicator checked")
