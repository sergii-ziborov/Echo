# City catalog, revision 3

The [numeric catalog](catalog-v3.json) is the original Appendix A in compact form. [Art directions](art-v3.json) preserve the bilingual names, landmarks, local finale and reference URL from the brief. The individual city files retain the earlier research notes for comparison. Their ideas and clearance questions are reference material, not an assertion that the shipped art matches a particular photograph or that commercial clearance is complete.

## Data

A row contains the stable ID, maximum copies, delay in 60 Hz ticks, arrival, indexed chimneys, solid circles, flights, optional star and the expected final tick. Spatial values are in tens of world units. Positive Y points up. Each flight gives the vehicle code, departure tick, direction of travel and the two Y values. Plane and seaplane passes last 300 ticks, helicopters 360 and jets 180. X runs between −80 and 1080. The world is 1000 × 1500 on every screen.

The Swift importer output in [CityAtlas.swift](../../Echo/Simulation/Flight/CityAtlas.swift) omits finish ticks, alternative routes and test expectations. Production reads Swift values only. The [test fixtures](../../EchoTests/FlightRouteFixtures.swift) live outside the app targets. House IDs are zero-based. The star detour index is the number of houses already visited.

## Reproduce

Run these commands from the repository root on a machine with Swift 6 and Python 3.

```sh
python3 docs/cities/tools/import_v3.py --check
python3 docs/cities/tools/verify.py
```

Verification runs the supplied Appendix B script on the checked-in catalog, checks its output against [the independent controls](preflight-v3.txt), compiles the production simulation without UI frameworks and compares every replay to the [recorded traces](routes-v3.json). No signing, network, simulator or original attachment is required. Rebuilding Swift from reviewed data uses `python3 docs/cities/tools/import_v3.py`. To reimport the original Markdown explicitly, pass `--brief /path/to/file.md`. Only use `python3 docs/cities/tools/verify.py --write` after reviewing a change. It checks the independent controls before writing measured traces.

For each trace, start at rest and hold each chimney position for its corresponding count in `perTarget`. For `via` insert the star after `viaAfter` targets. For `wrist` use the shortened list. These are deterministic input recordings. They do not measure human play time or device performance.

## Recorded results

All 30 ordinary, 30 Unhurried, 30 standalone Watch and 20 optional star routes finished without rewinds. The 30 ordinary routes total 27,732 simulation ticks (462.2 seconds). Rovaniemi has its first snow event on tick 64, its first delivery on 78, the first copy on 288 and the final delivery on 590. Turning back after tick 244 causes an encounter at 383. The rewind restores tick 203 and one light. The corrected route finishes on 590. New York City finishes on tick 1351, or on 1334 after collecting the star on 638.

## Reference use

The notes below describe issues for a release review. References identify architectural details. The links do not license photographs, textures, maps, trademarks, light installations or 3D assets. Confirm the rendered forms and promotional images for the intended territories. For example, check the [Paris tower lighting](https://www.toureiffel.paris/en/business/use-image-of-eiffel-tower), [Tokyo Tower](https://www.tokyotower.co.jp/inquiry/license/), [Colosseum park](https://trasparenza.cultura.gov.it/index.php?id_doc=87&id_oggetto=5), [Barcelona](https://blog.sagradafamilia.org/en/legal-notice/) and [New York skyline](https://www.esbnyc.com/licensing-application). No endorsement is implied.

An extra check in [the Swift runner](tools/main.swift) sends the sleigh toward chimney 12 first in New York. It lights 10 and 3 on the way there. The changed delivery order finishes on tick 1328 without a star or rewind and verifies all five copy births. This check sits outside the 110 original controls.
