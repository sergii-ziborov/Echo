# City catalog, revision 3

The [numeric catalog](catalog-v3.json) is the original Appendix A in compact form. [Art directions](art-v3.json) preserve the bilingual names, landmarks, local finale and reference URL from the brief. The individual city files retain the earlier research notes for comparison. Their ideas and clearance questions are reference material, not an assertion that the shipped art matches a particular photograph or that commercial clearance is complete.

## Data

A row contains the stable ID, maximum copies, delay in 60 Hz ticks, arrival, indexed chimneys, solid circles, flights, optional star and the expected final tick under the original constant-speed rules. Spatial values are in tens of world units. Positive Y points up. Each flight gives the vehicle code, departure tick, direction of travel and the two Y values. Plane and seaplane passes last 300 ticks, helicopters 360 and jets 180. X runs between −80 and 1080. The world is 1000 × 1500 on every screen.

The Swift importer output in [CityAtlas.swift](../../Echo/Simulation/Flight/CityAtlas.swift) omits finish ticks, alternative routes and test expectations. Production reads Swift values only. The [test fixtures](../../EchoTests/FlightRouteFixtures.swift) live outside the app targets. House IDs are zero-based. The star detour index is the number of houses already visited.

## Flight rules 2

The sleigh starts at 260 units per second. Each distinct delivery adds 0.3% of the starting speed from the next tick onward. On the last leg in New York, 14 deliveries bring the sleigh to 270.92 units per second. The star multiplies that speed by up to 1.25. A rewind restores the delivered set and the corresponding speed. Each copy follows the stored positions exactly. City data and save catalog revision 3 are unchanged.

## Reproduce

Run these commands from the repository root on a machine with Swift 6 and Python 3.

```sh
python3 docs/cities/tools/import_v3.py --check
python3 docs/cities/tools/verify.py
```

Verification checks Appendix B with the original rules against [the archived controls](preflight-v3.txt). It then runs the independent Python simulation with the new delivery bonus, compiles the production Swift simulation without UI frameworks and checks both the updated timings and the [recorded traces](routes-v3.json). No signing, network, simulator or original attachment is required. Rebuilding Swift from reviewed data uses `python3 docs/cities/tools/import_v3.py`. To reimport the original Markdown explicitly, pass `--brief /path/to/file.md`. Only use `python3 docs/cities/tools/verify.py --write` after reviewing a change. It checks the independent controls before writing measured traces.

For each trace, start at rest and hold each chimney position for its corresponding count in `perTarget`. For `via` insert the star after `viaAfter` targets. For `wrist` use the shortened list. These are deterministic input recordings. They do not measure human play time or device performance.

## Recorded results

All 30 ordinary, 30 Unhurried, 30 standalone Watch and 20 optional star routes finished without rewinds. The 30 ordinary routes total 27,348 simulation ticks (455.8 seconds). Rovaniemi has its first snow event on tick 64, its first delivery on 78, the first copy on 288 and the final delivery on 586. Turning back after tick 244 causes an encounter at 383. The rewind restores tick 203 and one light. The corrected route finishes on 586. New York City finishes on tick 1322, or on 1305 after collecting the star on 632.

## Reference use

The notes below describe issues for a release review. References identify architectural details. The links do not license photographs, textures, maps, trademarks, light installations or 3D assets. Confirm the rendered forms and promotional images for the intended territories. For example, check the [Paris tower lighting](https://www.toureiffel.paris/en/business/use-image-of-eiffel-tower), [Tokyo Tower](https://www.tokyotower.co.jp/inquiry/license/), [Colosseum park](https://trasparenza.cultura.gov.it/index.php?id_doc=87&id_oggetto=5), [Barcelona](https://blog.sagradafamilia.org/en/legal-notice/) and [New York skyline](https://www.esbnyc.com/licensing-application). No endorsement is implied.

An extra check in [the Swift runner](tools/main.swift) sends the sleigh toward chimney 12 first in New York. It lights 10 and 3 on the way there. The changed delivery order finishes on tick 1302 without a star or rewind and verifies all five copy births. This check sits outside the 110 original controls.
