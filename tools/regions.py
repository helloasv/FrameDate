"""Build a reviewable offline world calendar from pinned holiday rules and IANA zones."""
import json
from pathlib import Path
import warnings
import holidays
import tzdata

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'tmp' / 'candidates'
OUT.mkdir(exist_ok=True, parents=True)
ZONEINFO = Path(tzdata.__file__).parent / 'zoneinfo'
years = [2026, 2027]
# Separate reviewed sources for official working weekends and national calendars.
official = {'CN', 'US', 'GB'}
entries = {}
with warnings.catch_warnings(record=True) as messages:
    warnings.simplefilter('always')
    for country in sorted(holidays.list_supported_countries(include_aliases=False)):
        if country in official or len(country) != 2:
            continue
        dates = holidays.country_holidays(country, years=years, language='en_US', expand=False)
        records = {d.isoformat(): title for d, title in sorted(dates.items()) if d.year in years}
        if all(any(k.startswith(str(y)) for k in records) for y in years):
            entries[country] = records
    for item in sorted({str(w.message) for w in messages}):
        print(item)
regions = set(entries) | official
zones = {}
for line in (ZONEINFO / 'zone.tab').read_text(encoding='utf-8').splitlines():
    if not line or line.startswith('#'):
        continue
    code, location, zone, *_ = line.split('\t')
    if code in regions:
        zones[zone] = code
# Preserve explicit country rows (e.g. Europe/Bratislava); do not infer a
# territory from a generic GMT offset, a shared abbreviation or an ocean.
for line in (ZONEINFO / 'tzdata.zi').read_text(encoding='utf-8').splitlines():
    if line.startswith('L '):
        _, target, alias = line.split()
        if '/' in alias and target in zones and not alias.startswith('Etc/'):
            zones.setdefault(alias, zones[target])
data = dict(holidays=holidays.__version__, tzdata=tzdata.__version__, zones=zones, regions=entries)
(OUT / 'regions.json').write_text(json.dumps(data,ensure_ascii=False,sort_keys=True,indent=2)+'\n',encoding='utf-8',newline='\n')
print(len(regions), 'calendars', len(zones), 'zone IDs', sum(map(len, entries.values())), 'regional dates')
