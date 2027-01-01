"""Independent acceptance tests against plans at 899d526; standard library only.

Run: python tests/clan_law_contract.py [--strict-plan]
     python tests/clan_law_contract.py --founders [--lua texlua]

No new Lua module IDs assumed. Find ACS definitions by their published player-
facing names; use familiar native XML links, existing founder entry points and
LuaHelper:UnLockGong. --strict-plan adds detailed design-draft topology checks;
provisional numeric tuning (damage, prices, exact times) is never asserted.
The real ACS engine/UI and its built-in table definitions are not in this checkout.
"""
from __future__ import annotations

import argparse
import collections
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import unittest
import unicodedata
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / "NarutoUniverse"
FIXTURE = Path(__file__).with_name("clan_law_plan_contract.json")
PLANS = json.loads(FIXTURE.read_text(encoding="utf-8"))
STAGES = {"Qi": 0, "Dan1": 1, "Dan2": 2, "God": 3, "God2": 4}


def norm(value):
    return ' '.join(re.findall(r'[^\W_]+', unicodedata.normalize('NFKC', value or '').casefold().replace('ё', 'е')))


def display(node):
    return (node.findtext('DisplayName') or node.get('DisplayName') or '').strip()


def matches(value, fragments):
    words = norm(value).split()
    return all(any(w.startswith(norm(part)) for w in words) for part in fragments)


class Contract:
    def __init__(self):
        self.defs = collections.defaultdict(list)
        self.records = []
        self.errors = []
        self.files = sorted((MOD / 'Settings').rglob('*.xml'))
        for path in self.files:
            try:
                root = ET.parse(path).getroot()
            except ET.ParseError as exc:
                self.errors.append(f'{path.relative_to(ROOT)}: {exc}')
                continue
            for child in root.findall('List/*'):
                name = child.get('Name')
                if name:
                    self.defs[name].append((child, path))
                    self.records.append((child, path))
        self.gongs = [n for n, p in self.records if n.tag == 'Gong' and 'Practice' in p.parts]
        self.trees = [n for n, p in self.records if n.tag == 'Node' and 'Tree' in p.parts]
        self.stories = [n for n, p in self.records if n.tag == 'Story' and 'MapStories' in p.parts]
        self.scripts = '\n'.join(path.read_text(encoding='utf-8-sig') for path in sorted((MOD/'Scripts').glob('*.lua')))
        # Visible labels in Lua strings or native definitions are evidence of
        # registration only; comments or documentation alone must not count.
        self.labels = [display(n) for n, _ in self.records]
        clean = re.sub(r'--\[\[.*?\]\]', '', self.scripts, flags=re.S)
        clean = re.sub(r'--[^\n]*', '', clean)
        self.labels += [m.group(2) for m in re.finditer(r"([\"'])(.*?)(?<!\\)\1", clean)]

    def one(self, key):
        definitions = self.defs.get(key, [])
        if len(definitions) != 1:
            raise AssertionError(f'{key}: expected one mod definition, got {len(definitions)}')
        return definitions[0][0]

    def gong(self, plan):
        candidates = [n for n in self.gongs if matches(display(n), plan['title_stems'])]
        if len(candidates) != 1:
            raise AssertionError(f"{plan['title']}: expected one native Gong, found {len(candidates)}")
        return candidates[0]

    def nodes(self, plan):
        gong = self.gong(plan)
        return [n for n in self.trees if n.get('Gong') == gong.get('Name')]

    def find_book_node(self, nodes, expected):
        if expected['source']:
            candidates = [n for n in nodes if n.findtext('Esoterica') == expected['source']]
        else:
            candidates = [n for n in nodes if norm(display(n)) == norm(expected['title']) or
                          any(norm(display(book)) == norm(expected['title'])
                              for book, _ in self.defs.get(n.findtext('Esoterica'), []))]
        if len(candidates) != 1:
            raise AssertionError(f"{expected['title']} ({expected['source'] or 'new book'}): expected one linked node, found {len(candidates)}")
        return candidates[0]


class CommonContract(unittest.TestCase):
    def test_xml_parse_and_unique_ids(self):
        self.assertEqual(DATA.errors, [])
        duplicates = {k: [str(p.relative_to(ROOT)) for _, p in v] for k, v in DATA.defs.items() if len(v) > 1}
        self.assertEqual(duplicates, {}, 'Duplicate native definition IDs')

    def test_tree_owners_exist(self):
        known = {g.get('Name') for g in DATA.gongs}
        for node in DATA.trees:
            with self.subTest(node=node.get('Name')):
                self.assertIn(node.get('Gong'), known, 'Orphan skill-tree node')

    def test_no_out_of_scope_senju_laws(self):
        for fragments in [('тысячелетн', 'лес'), ('природн', 'гармони'), ('несокрушим', 'жизн')]:
            with self.subTest(law=fragments):
                self.assertFalse(any(matches(display(n), fragments) for n in DATA.gongs),
                                 'An unscheduled law was registered as a Gong')

    def test_ember_remains_separate_and_old_manual_ids_keep_effect(self):
        ember = DATA.one('NR_Ember')
        self.assertEqual(ember.tag, 'Gong')
        self.assertIn('тлеющей печати', norm(display(ember)))
        self.assertEqual([x.get('Level') for x in ember.findall('Stages/Stage')], ['3','6','9','12'])
        nodes = [n for n in DATA.trees if n.get('Gong') == 'NR_Ember']
        self.assertEqual({n.findtext('Esoterica') for n in nodes}, {'NR_Breath','NR_Reservoir'})
        for book, prop, value in [('NR_Breath','AddV',100), ('NR_Reservoir','BAddP',0.10)]:
            manual = DATA.one(book)
            self.assertEqual(manual.tag, 'Esoterica')
            modifier = DATA.one(manual.findtext('Modifier'))
            bonus = modifier.find("Properties/li[@Name='NpcLingMaxValue']")
            self.assertIsNotNone(bonus, book)
            self.assertAlmostEqual(float(bonus.get(prop)), value)

    def test_confirmed_secret_action_labels(self):
        # Names are public plan labels, not hardcoded Lua IDs. This is a
        # discoverability/catalog check, not an assertion that the actions work.
        # Heavenly Meridian's three numeric series use one shared selector;
        # they need the actual game interaction in PALM-1..3 instead.
        secret_groups = {
            'Still-Sky': ('Малое небесное вращение', 'Великое небесное вращение', 'Небесная крепость', 'Абсолютное вращение'),
            'Pure-Spring': ('Небесное иглоукалывание', 'Очищение внутреннего потока', 'Второе дыхание меридианов', 'Нефритовое перерождение'),
            'Lunar-Legacy': ('Всевидящее око', 'Лунное предчувствие', 'Единое зрение', 'Небесный наблюдатель'),
            'Eternal-Spring': ('Пробуждение жизненной силы', 'Передача жизненной силы', 'Возрождение тканей', 'Бессмертное тело великого предка'),
        }
        labels = [norm(label) for label in DATA.labels]
        for law, secrets in secret_groups.items():
            for title in secrets:
                with self.subTest(law=law, secret=title):
                    self.assertTrue(any(norm(title) in label for label in labels), f'No player-facing secret action label: {title}')

    def test_reincarnator_catalog(self):
        # The plan's proposed ACS creation route is the native reincarnate catalog.
        # Profiles may have renamed or original biographies; don't freeze names,
        # child age, exact stats or preliminary talent percentages.
        files = [p for p in DATA.files if 'Npc' in p.parts and any('reincarnat' in x.casefold() for x in p.parts)]
        self.assertTrue(files, 'No native reincarnator catalog under Settings/Npc')
        entries = []
        for path in files:
            tree = ET.parse(path).getroot()
            records = tree.findall('List/*')
            if not records:
                records = list(tree)
            entries.extend(records)
        self.assertGreaterEqual(len(entries), 4, 'Four selectable profiles required; verify distinct bloodlines in ACS')


class LawContract(unittest.TestCase):
    # Each law has its own test method so unrelated requirements still run on failure.
    def check_law(self, plan):
        gong = DATA.gong(plan)
        gong_id = gong.get('Name')
        self.assertNotEqual(gong_id, 'NR_Ember')
        self.assertTrue(gong.findtext('Desc') or gong.findtext('SelectDesc'), 'Missing player-facing explanation')
        element = (gong.findtext('ElementKind') or '').casefold()
        allowed = {e.casefold() for e in plan['elements']}
        self.assertIn(element, allowed, 'Wrong ACS element (not the Naruto technique element)')
        stages = gong.findall('Stages/Stage')
        self.assertTrue(stages, 'No native cultivation stages')
        levels = [int(s.get('Level')) for s in stages]
        self.assertEqual(levels, sorted(set(levels)), 'Stages must have ascending, unique levels')
        self.assertTrue(levels[0] < 6 < levels[-1], 'Needs real pre- and post-core progression')
        gold = [(s.get('Level'), n) for s in stages for n in s.findall('Necks/Neck') if n.get('Kind') == 'Gold']
        self.assertEqual([level for level, _ in gold], ['6'], 'Exactly one native Golden Core transition at level 6')
        self.assertEqual([n.get('Kind') for n in stages[-1].findall('Necks/Neck')][-1:], ['God'])
        for stage in stages:
            locs = [float(n.get('Location')) for n in stage.findall('Necks/Neck')]
            self.assertTrue(locs and all(0 <= loc <= 1 for loc in locs), 'Missing or invalid breakthrough locations')
            self.assertEqual(locs, sorted(set(locs)), 'Breakthroughs must be unique and ordered')
            self.assertGreater(float(stage.findtext('Value')), 0)
        # Counts, exact levels and numerical weights are design-draft details;
        # report rather than silently accepting missing stages in strict mode.
        if STRICT:
            self.assertEqual(levels, plan['stage_levels'])
            self.assertEqual(sum(len(s.findall('Necks/Neck')) for s in stages), plan['necks'])

    def check_tree(self, plan):
        nodes = DATA.nodes(plan)
        self.assertTrue(nodes, 'No linked native skill tree')
        ids = {n.get('Name'): n for n in nodes}
        self.assertEqual(len(ids), len(nodes), 'Duplicate node IDs')
        book_ids = [n.findtext('Esoterica') for n in nodes if n.findtext('Esoterica')]
        self.assertEqual(len(book_ids), len(set(book_ids)), 'Same book appears more than once in one law tree')
        actual_levels = {n.findtext('Level') for n in nodes}
        self.assertTrue(set(STAGES) <= actual_levels, 'Missing early, post-core or late-game book tiers')
        for node in nodes:
            with self.subTest(node=node.get('Name')):
                level = node.findtext('Level')
                self.assertIn(level, STAGES)
                source = node.findtext('Esoterica')
                if source and source in DATA.defs:
                    book = DATA.one(source)
                    self.assertEqual(book.tag, 'Esoterica')
                    self.assertEqual(book.findtext('GLevel'), level, 'Book and node level mismatch')
                    for mod in [book.findtext('Modifier')]:
                        if mod and mod.startswith('NR_'):
                            self.assertEqual(DATA.one(mod).tag, 'Modifier')
                elif source and source.startswith('NR_'):
                    self.fail(f'Dangling mod book reference: {source}')
                elif source:
                    # No base game definitions available: known vanilla IDs are
                    # from the pinned plan, not guessed from naming conventions.
                    self.assertIn(source, VANILLA_SOURCES, 'Unknown external book ID; verify against ACS')
                for pre in node.findall('PreUnit/li'):
                    self.assertIn(pre.text, ids, 'Missing/cross-law prerequisite node')
                    self.assertLessEqual(STAGES[ids[pre.text].findtext('Level')], STAGES[level], 'Prerequisite on later tier')
        def visit(node_id, ancestors, visited):
            self.assertNotIn(node_id, ancestors, 'Circular book prerequisites')
            if node_id in visited:
                return
            if node_id not in ids:
                self.fail(f'Orphan prerequisite: {node_id}')
            for pre in ids[node_id].findall('PreUnit/li'):
                visit(pre.text, ancestors | {node_id}, visited)
            visited.add(node_id)
        visited = set()
        for name in ids:
            visit(name, set(), visited)
        # The two distinctly named schools were explicitly agreed. Their books
        # should be in the actual tree, not simply mentioned in a description.
        schools = [DATA.find_book_node(nodes, {'title': name, 'source': None}) for name in plan['schools']]
        self.assertEqual(len({n.get('Name') for n in schools}), 2)
        for school in schools:
            self.assertGreaterEqual(STAGES[school.findtext('Level')], STAGES['Dan2'], 'School selected before Golden Core')
        # Shared old/vanilla books must reference the very same IDs to avoid
        # learning/bonuses twice. These are known, public engine IDs.
        for expected in plan['books']:
            if expected['source']:
                self.assertIn(expected['source'], book_ids, f"Missing planned shared book: {expected['source']}")
        if STRICT:
            self.assertGreaterEqual(len(nodes), len(plan['books']), 'Incomplete planned tree (secrets may add extra nodes)')
            mapping = {}
            for expected in plan['books']:
                with self.subTest(book=expected['title']):
                    node = DATA.find_book_node(nodes, expected)
                    self.assertEqual(node.findtext('Level'), expected['stage'])
                    mapping[expected['number']] = node
            for expected in plan['books']:
                if expected['number'] not in mapping or any(p not in mapping for p in expected['pre']):
                    continue
                got = {p.text for p in mapping[expected['number']].findall('PreUnit/li')}
                required = {mapping[p].get('Name') for p in expected['pre']}
                self.assertTrue(required <= got, f"{expected['title']}: missing planned prerequisites {required - got}")

    def check_mutex(self, plan):
        nodes = DATA.nodes(plan)
        schools = [DATA.find_book_node(nodes, {'title': name, 'source': None}) for name in plan['schools']]
        ids = [node.findtext('Esoterica') for node in schools]
        self.assertTrue(all(ids), 'Both schools need separate learnable books')
        books = [DATA.one(book) for book in ids]
        for book in books:
            self.assertEqual(book.tag, 'Esoterica')
        # ACS's documented native mechanism is Esoterica/Mutex. If a custom
        # callback replaces it, this is a deliberate static FAIL / game gate:
        # prove the same behavior in both directions through teacher/library.
        for i, book in enumerate(books):
            mutex = book.find('Mutex')
            refs = set(re.findall(r'[A-Za-z0-9_]+', ' '.join(mutex.itertext()))) if mutex is not None else set()
            self.assertIn(ids[1-i], refs, f"{display(book)}: no native exclusion of opposite school; prove equivalent restriction in game")

    def check_story(self, plan):
        title = plan.get('story')
        if title is None:
            self.skipTest('First law is awarded by foundation, not a mandatory adventure')
        # Use the known MapStories entry point. If an engine-backed alternative
        # is consciously used, this test flags it for real-game verification.
        stories = [story for story in DATA.stories if norm(title) in norm(display(story))]
        if not stories:
            # Some native Story versions use a Title instead of DisplayName.
            stories = [story for story in DATA.stories if norm(title) == norm(story.findtext('Title'))]
        self.assertEqual(len(stories), 1, f'Missing or duplicate native adventure: {title}')
        story, = stories
        choices = story.findall('Selections/li')
        self.assertGreaterEqual(len(choices), 2, 'Adventure does not expose a decision')
        self.assertTrue(all(c.findtext('Display') for c in choices), 'Invisible adventure choice')
        self.assertTrue(any(c.findtext('OKResult') for c in choices), 'No actual event callback')
        # Existing XML links to public Lua functions: resolve explicit calls,
        # without requiring any new module/function names.
        for c in choices:
            for module, func in re.findall(r'GameMain:GetMod\([\"\']([^\"\']+)[\"\']\)\s*:\s*(\w+)\s*\(', c.findtext('OKResult') or ''):
                pattern = rf'GameMain:NewMod\s*\(\s*[\"\']{re.escape(module)}[\"\']\s*\)'
                self.assertRegex(DATA.scripts, pattern, f'Adventure callback points at unregistered module {module}')
                # Method assignment and declaration are both legitimate Lua.
                self.assertRegex(DATA.scripts, rf'(?:\bfunction\s+[\w.]+[:.]{re.escape(func)}\s*\(|\b[\w.]+\.{re.escape(func)}\s*=\s*function\b)')


# Dynamic test generation keeps each failure identified by canonical design ID.
for plan in PLANS:
    def make(kind, p):
        return lambda self: getattr(self, kind)(p)
    code = plan['id'].replace('-', '_')
    for kind in ('check_law', 'check_tree', 'check_mutex', 'check_story'):
        setattr(LawContract, f'test_{code}_{kind[6:]}', make(kind, plan))

VANILLA_SOURCES = {book['source'] for p in PLANS for book in p['books'] if book['source'] and not book['source'].startswith('NR_')}


def run_founders(lua_executable):
    # ACS mock invokes existing public founder methods and sees native unlocks.
    # The catalog lookup handles arbitrary future internal Gong IDs. A missing
    # definition is reported as missing, not silently skipped.
    exe = lua_executable or next((p for p in ('lua5.3', 'lua', 'texlua', 'lua5.4') if shutil.which(p)), None)
    if not exe:
        print('SKIP: no Lua 5.3 or compatible executable; run with --lua PATH', file=sys.stderr)
        return 2
    lua_test = Path(__file__).with_name('clan_law_founders.lua')
    script_paths = sorted((MOD / 'Scripts').glob('*.lua'))
    args = [exe, str(lua_test)]
    for clan in ('Uchiha','Uzumaki','Hyuga','Senju'):
        plan = next(p for p in PLANS if p['clan'] == clan and p['story'] is None)
        try:
            gong_id = DATA.gong(plan).get('Name')
        except AssertionError:
            gong_id = '<missing:' + plan['id'] + '>'
        args.append(gong_id)
    args.extend(str(p) for p in script_paths)
    return subprocess.run(args, cwd=ROOT, check=False).returncode


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--strict-plan', action='store_true', help='also enforce draft counts, stage layout, book names and dependency graph')
    parser.add_argument('--founders', action='store_true', help='run separate simulated founder integration tests')
    parser.add_argument('--lua', help='explicit Lua interpreter (e.g. texlua)')
    opts = parser.parse_args()
    STRICT = opts.strict_plan
    DATA = Contract()
    if opts.founders:
        sys.exit(run_founders(opts.lua))
    suite = unittest.defaultTestLoader.loadTestsFromModule(sys.modules[__name__])
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    sys.exit(0 if result.wasSuccessful() else 1)
