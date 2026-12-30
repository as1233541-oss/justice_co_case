#!/usr/bin/env python3
"""Checks the localisation files without a compiler:
  - English and Urdu define exactly the members that AppStrings declares
  - every `s.something` used in lib/ exists in AppStrings
Run from the project root:  python3 tool/check_strings.py
"""
import re
import sys
from pathlib import Path

MEMBER = re.compile(r'^\s{2}(?:String|List<String>)\s+(?:get\s+)?(\w+)')
ABSTRACT = re.compile(r'^\s{2}(?:String|List<String>)\s+(?:get\s+)?(\w+)(?:\([^)]*\))?;\s*$')

base = Path('lib/l10n/app_strings.dart').read_text(encoding='utf-8').splitlines()
declared = {m.group(1) for line in base if (m := ABSTRACT.match(line))}
concrete = {m.group(1) for line in base if (m := MEMBER.match(line)) and not ABSTRACT.match(line)}

def implemented(path):
    return {m.group(1) for line in Path(path).read_text(encoding='utf-8').splitlines() if (m := MEMBER.match(line))}

en = implemented('lib/l10n/app_strings_en.dart')
ur = implemented('lib/l10n/app_strings_ur.dart')

problems = []
for name, got in (('English', en), ('Urdu', ur)):
    for m in sorted(declared - got):
        problems.append(f'{name} is missing: {m}')
    for m in sorted(got - declared):
        problems.append(f'{name} has an unknown member: {m}')

known = declared | concrete
used = set()
for path in Path('lib').rglob('*.dart'):
    if 'l10n' in path.parts:
        continue
    for m in re.finditer(r'\bs\.(\w+)', path.read_text(encoding='utf-8')):
        used.add(m.group(1))
for m in sorted(used - known):
    problems.append(f'used in lib/ but not defined: s.{m}')

print(f'{len(declared)} strings declared, {len(en)} in English, {len(ur)} in Urdu, {len(used)} used in screens')
if problems:
    print('\n'.join(problems))
    sys.exit(1)
print('OK: English, Urdu and the screens agree')
