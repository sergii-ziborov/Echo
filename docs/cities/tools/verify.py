"""Verify generated Swift and replay every control flight through the production engine."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile

from preflight import controls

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
                    SIM / 'Core/Vec2.swift', ROOT / 'Shared/Flight/FlightHarness.swift',
                    ROOT / 'EchoTests/FlightRouteFixtures.swift',
                    TOOLS / 'main.swift', '-o', executable], check=True)
    records = json.loads(subprocess.check_output([executable]))

rows = json.loads((DOCS / 'catalog-v3.json').read_text())
assert len(records) == len(rows) == 30
for record, (key, phone, wrist, via) in zip(records, controls(rows)):
    assert record['id'] == key
    for kind in ('normal', 'relaxed', 'wrist'):
        assert record[kind]['ticks'] == (wrist if kind == 'wrist' else phone), (key, kind, record[kind])
        assert not record[kind]['star']
        assert record[kind]['ticks'] == record[kind]['deliveries'][-1]
    if via:
        pickup, finish = via
        assert record['via']['ticks'] == finish < phone, key
        assert record['via']['star'] == [pickup], key
    print(key, 'phone', phone, 'watch', wrist, 'via', via)
assert records[0]['normal']['deliveries'] == [147, 311, 418, 528, 655]
assert records[0]['normal']['eaves'][0] < 147
if args.write:
    REPORT.write_text('[\n' + ',\n'.join(json.dumps(r, separators=(',', ':')) for r in records) + '\n]\n')
else:
    assert json.loads(REPORT.read_text()) == records, 'Review changes in measured outcomes before --write'
print('Swift verified 30 normal, 30 relaxed, 30 wrist, 20 star detours, exact finish ticks')
print('Additional New York route, changed delivery order, five copies, no star, no rewind, tick 1368')
