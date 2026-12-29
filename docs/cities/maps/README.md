# Offline city maps

[Strasbourg on iPhone](strasbourg.jpg) · [Apple Watch](watch.png) · [All 30 districts](cities.jpg)

[Download the game atlas (JSON)](https://raw.githubusercontent.com/sergii-ziborov/Echo/main/Echo/Christmas/Flight/TownGeography.json)
or [view TownGeography.json in this revision](../../../Echo/Christmas/Flight/TownGeography.json).
The game bundles this file for all 30 cities. It needs no map server during play.

## Credits and licence

Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
Vector tiles from [OpenFreeMap](https://openfreemap.org) · © [OpenMapTiles](https://openmaptiles.org).
The tile snapshot is `20261227_080001_pt`. The [extractor](../../../scripts/art/maps/extract.py)
records the endpoint, and [districts.json](districts.json) lists the tile coordinates,
landmarks, map frames and local references for each district.

The derived geographic database is available under the
[Open Data Commons Open Database License 1.0 (ODbL)](https://opendatacommons.org/licenses/odbl/1-0/).
This licence applies only to the derived map data. The game code, level design,
illustrations, music and other assets retain their own terms.

## Reading the atlas

Each city ID selects a district in game coordinates. The playfield spans
1,000 × 1,500 units, with extra scenery beyond the edges. The `rings` arrays
outline water and islands using the even–odd fill rule. The `streets` and
`bridges` arrays hold polylines with drawing widths. The `crossing` array
marks a featured bridge when present. The `boats` paths guide animated craft.

These are game-scale maps. We rotate and scale each district, smooth banks
and simplify the street network. Where space is tight, we shift shorelines,
roads and crossings together to keep them aligned and leave room for all
fixed delivery houses. Detail varies by district. Small channels, minor
streets and closely spaced bridges may be omitted. Some narrow rivers use
a visible width drawn around the mapped centreline. Boat paths are animation
routes. The atlas is unsuitable for real-world navigation.

## Verification

`SantaTownMotionTests` checks the ground clearance of the 294 delivery
houses and the smaller scenery, bridge landings, a crossing of all four
branches of the Ill at Strasbourg, and animated vehicle and boat tracks.
The atlas contains 1,687 selected street sections and 148 crossings,
including those in the extended camera area.

## Rebuilding the atlas

Run these commands from the repository root with Python 3.14 (tested with
3.14.3). The first extraction needs network access to the pinned tile snapshot.

```sh
python3.14 -m venv build/37/env
. build/37/env/bin/activate
python -m pip install -r scripts/art/maps/requirements.txt
python scripts/art/maps/extract.py
python scripts/art/maps/compose.py
```

Extraction caches vector tiles in `build/37/tiles/` and writes intermediate
files under `build/37/`. Composition uses the district frames and the fixed
house positions in [catalog-v3.json](../catalog-v3.json). It selects streets,
crossings and boat routes, then replaces the bundled atlas. Retain the tile
cache to rebuild offline if the upstream snapshot becomes unavailable.

To preview one district, pass the same city ID to both scripts. For example,
these commands write Strasbourg to `build/37/subset.json` and leave the
bundled atlas unchanged.

```sh
python scripts/art/maps/extract.py sxb
python scripts/art/maps/compose.py sxb
```

After rebuilding the atlas, regenerate the Watch plates from the updated
iOS Debug build installed in a simulator. Set `IOS_SIM_ID` to its identifier
and run `bash scripts/art/watch_plates.sh`. The watchOS app uses the resulting
30 JPEGs in `EchoWatch/Towns`.
