# City catalog, revision 3

The [numeric catalog](catalog-v3.json) is the original Appendix A in compact form. [Art directions](art-v3.json) preserve the bilingual names, landmarks, local finale and reference URL from the brief. The individual city files retain the earlier research notes for comparison. Their ideas and clearance questions are reference material, not an assertion that the shipped art matches a particular photograph or that commercial clearance is complete.

## Data

A row contains the stable ID, maximum copies, delay in 60 Hz ticks, arrival, indexed chimneys, solid circles, flights, optional star and the expected final tick under the original constant-speed rules. Spatial values are in tens of world units. Positive Y points up. Each flight gives the vehicle code, departure tick, direction of travel and the two Y values. Plane and seaplane passes last 300 ticks, helicopters 360 and jets 180. X runs between −80 and 1080. The world is 1000 × 1500 on every screen.

The Swift importer output in [CityAtlas.swift](../../Echo/Simulation/Flight/CityAtlas.swift) omits finish ticks, alternative routes and test expectations. Production reads Swift values only. The [test fixtures](../../EchoTests/FlightRouteFixtures.swift) live outside the app targets. House IDs are zero-based. The star detour index is the number of houses already visited.

## Flight rules 5

The red-nosed lead steers and collects treats and stars. On a replay, each clock marks a separate collision. Leader meets leader within 48 units and Santa meets Santa within 42. The silver sleigh follows the flown curve with a 72% harness. The intermediate pairs and cross contacts are harmless. Both clocks arm together after 24 ticks if the two gaps exceed 48 units, or later when both gaps reach 72. Each warning looks ahead up to 39 ticks.

A moving aircraft can hit the lead, either side of a pair or the sleigh. Each physics step sweeps the lead, the four pair centers and Santa’s seat along the flown curve. One milk charge shields the whole crossing, even if the aircraft takes longer than 90 ticks to clear the team.

The approach marker at the edge is harmless for two seconds. Helicopters in Prague, Lucerne, Istanbul, Tokyo and New York make a 192-tick circle tangent to the crossing at its midpoint. Their patrol lasts 552 ticks in total. The [schedule](tools/preflight.py) shifts departure times on selected routes to leave room for the entire team. It preserves the original catalog for comparison.

An abrupt mid-flight change of course can change velocity by up to 24% of cruise speed per tick. Releasing at cruise speed takes ten ticks to stop and adds 19.5 units at the initial pace. Unhurried still freezes immediately on release. Reaching a held target gives the player direct control of the next turn.

Santa throws a gift only when the sleigh reaches a roof. The team follows 297 units of the flown track on iPhone and 341.55 units on a standalone Apple Watch. A held roof sends the lead past the target along a clear approach. Dragging to the next roof takes control immediately. A gingerbread charge can rescue an aimed near miss by the sleigh.

The sleigh starts at 260 units per second. Each distinct delivery adds 0.3% of the starting speed from the next tick onward. On the last leg in New York, 14 deliveries bring the sleigh to 270.92 units per second. The star multiplies that speed by up to 1.25. A rewind restores the delivered set and the corresponding speed. Each copy follows the stored positions exactly. City data and save catalog revision 3 are unchanged.

## Reproduce

Run these commands from the repository root on a machine with Swift 6 and Python 3.

```sh
python3 docs/cities/tools/import_v3.py --check
python3 docs/cities/tools/verify.py
```

Verification checks Appendix B with the original rules against [the archived controls](preflight-v3.txt). It then runs the independent Python simulation with the distance between Santa and the lead, plus the delivery bonus, compiles the production Swift simulation without UI frameworks and checks both the updated timings and the [recorded traces](routes-v3.json). No signing, network, simulator or original attachment is required. Rebuilding Swift from reviewed data uses `python3 docs/cities/tools/import_v3.py`. To reimport the original Markdown explicitly, pass `--brief /path/to/file.md`. Only use `python3 docs/cities/tools/verify.py --write` after reviewing a change. It checks the independent controls before writing measured traces.

For each trace, start at rest and hold each chimney position for its corresponding count in `perTarget`. The lead can turn at the next waypoint before the previous roof lights up. Hold the last target until the sleigh reaches it. For `via` insert the star after `viaAfter` targets. For `wrist` use the shortened list. These are deterministic input recordings. They do not measure human play time or device performance.

## Recorded results

All 30 ordinary, 30 Unhurried, 30 standalone Watch and 20 optional star routes finished without rewinds. The 30 ordinary routes total 29,406 simulation ticks (490.10 seconds). Rovaniemi has its first snow event on tick 64, its first delivery on 147, the first copy on 288 and the final delivery on 655. Turning back after tick 244 causes an encounter at 387. The rewind restores tick 207 and one light. The corrected route finishes on 655. New York City finishes on tick 1388, or on 1371 after collecting the star on 634.

## Steering simulations

The stress check used 2,060 simulated attempts. Each attempt ended at the first crash, without rewinds. In the timing trials the pilot changed course 100 or 250 ms after the lead reached each waypoint. In the reaction trials it waited 5–16 ticks after Santa threw the gift. The final target stayed held until delivery. Touch offsets were sampled uniformly within a disk in map coordinates. Each case with offsets used ten seeds per city.

| Simulated input | Finished |
| --- | ---: |
| 100 or 250 ms timing delay | 57 / 60 |
| Aim error up to 30 units | 299 / 300 |
| Reaction delay and up to 30 units of error | 267 / 300 |
| Reaction delay and up to 75 units of error | 280 / 300 |
| Reaction delay and a detour toward the star | 169 / 200 |
| Standalone Watch with reaction delay | 291 / 300 |
| Nearest remaining roof first | 216 / 300 |
| Swap two adjacent deliveries | 241 / 300 |
| Total | 1,820 / 2,060 |

With the same input samples, completions went from 1,954 under rules 4 to 1,820 under rules 5. The first ten cities accounted for 654 wins in 670 attempts, the middle ten for 645 in 700 and the final ten for 521 in 690. The star trial measures completion even when the star has expired. These simulations describe steering rules and route difficulty. Human completion rates require playtesting.

## Reference use

The notes below describe issues for a release review. References identify architectural details. The links do not license photographs, textures, maps, trademarks, light installations or 3D assets. Confirm the rendered forms and promotional images for the intended territories. For example, check the [Paris tower lighting](https://www.toureiffel.paris/en/business/use-image-of-eiffel-tower), [Tokyo Tower](https://www.tokyotower.co.jp/inquiry/license/), [Colosseum park](https://trasparenza.cultura.gov.it/index.php?id_doc=87&id_oggetto=5), [Barcelona](https://blog.sagradafamilia.org/en/legal-notice/) and [New York skyline](https://www.esbnyc.com/licensing-application). No endorsement is implied.

An extra check in [the Swift runner](tools/main.swift) sends the sleigh toward chimney 12 first in New York. It lights 10 and 3 on the way there. The changed delivery order finishes on tick 1368 without a star or rewind and verifies all five copy births. This check sits outside the 110 original controls.
