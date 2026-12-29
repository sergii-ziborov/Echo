"""Keep the Blender recipes, production IDs and recorded stills linked."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
source = root / "ArtSource"
cities = json.loads((root / "docs/cities/art-v3.json").read_text())
assert len(cities) == len({record["id"] for record in cities}) == 30
for number, city in enumerate(cities, 1):
    code = city["id"]
    folder = source / code
    folder.mkdir(exist_ok=True)
    prefix = f"city{number:02}"
    files = sorted(str(p.relative_to(root)) for p in (root / "Shared/Art").rglob(f"{prefix}*.png"))
    assert files and (root / f"docs/santa/frames/{number:02}-{code}.jpg").is_file()
    recipe = dict(
        city=code, number=number, title=city["en"], reference=city["source"],
        script="scripts/art/winter.py", scene="scripts/art/" + ("town.py" if number in (1,29) else "landmarks.py"),
        renderPass="sites" if number in (1,29) else "cities", assets=files,
        ground="Echo/Christmas/Flight/TownPainting.swift",
        animation="Echo/Christmas/Flight/CityFinale.swift",
        capture=f"docs/santa/frames/{number:02}-{code}.jpg"
    )
    (folder / "source.json").write_text(json.dumps(recipe, ensure_ascii=False, indent=2) + "\n")
