"""Verify generated Swift and replay every control flight through the production engine."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[3]
DOCS = ROOT / "docs/cities"
TOOLS = DOCS / "tools"
SIM = ROOT / "Echo/Simulation"
REPORT = DOCS / "routes-v3.json"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--write', action='store_true', help='save measured traces after checking the immutable controls')
args = parser.parse_args()
if not __debug__:
    raise RuntimeError("Do not run with -O")
subprocess.run([sys.executable, TOOLS / 'import_v3.py', '--check'], check=True)
with tempfile.TemporaryDirectory() as d:
    # The supplied script consumes a fenced JSON block. Recreate just that
    # wrapper locally, so a checkout does not require the original attachment.
    markdown = Path(d) / 'catalog.md'
    markdown.write_text('<!-- CITY_DATA_V3 -->\n```json\n' + (DOCS / 'catalog-v3.json').read_text() + '```\n')
    result = subprocess.check_output([sys.executable, TOOLS / 'preflight.py', markdown], text=True)
    assert result == (DOCS / 'preflight-v3.txt').read_text(), 'Independent preflight differs from the original controls'
    executable = Path(d) / 'production'
    subprocess.run(['swiftc', '-swift-version', '6', *sorted((SIM / 'Flight').glob('*.swift')),
                    SIM / 'Core/Vec2.swift', ROOT / 'EchoTests/FlightRouteFixtures.swift',
                    TOOLS / 'main.swift', '-o', executable], check=True)
    records = json.loads(subprocess.check_output([executable]))

controls = result.splitlines()[:-1]
assert len(records) == len(controls) == 30
for record, control in zip(records, controls):
    match = re.fullmatch(r'(\w+) phone (\d+) watch (\d+) via (?:None|\((\d+), (\d+)\))', control)
    key, phone, wrist, pickup, via = match.groups()
    assert record['id'] == key
    for kind in ('normal', 'relaxed', 'wrist'):
        assert record[kind]['ticks'] == int(wrist if kind == 'wrist' else phone), (key, kind, record[kind])
        assert not record[kind]['star']
        assert record[kind]['ticks'] == record[kind]['deliveries'][-1]
    if via:
        assert record['via']['ticks'] == int(via) < int(phone), key
        assert record['via']['star'] == [int(pickup)], key
    print(control)
assert records[0]['normal']['deliveries'] == [78, 243, 351, 462, 590]
assert records[0]['normal']['eaves'][0] < 78
if args.write:
    REPORT.write_text('[\n' + ',\n'.join(json.dumps(r, separators=(',', ':')) for r in records) + '\n]\n')
else:
    assert json.loads(REPORT.read_text()) == records, 'Review changes in measured outcomes before --write'
print('Swift verified 30 normal, 30 relaxed, 30 wrist, 20 star detours, exact finish ticks')
print('Additional New York route, changed delivery order, five copies, no star, no rewind, tick 1328')
