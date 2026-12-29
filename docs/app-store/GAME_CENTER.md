# Game Center · 2.0

The album and route records work offline. [WinterCenter](../../Echo/Christmas/Services/WinterCenter.swift) opens Game Center on demand. Its verified-board set is empty. **No 2.0 score uploads are enabled.** The identifiers below are proposals only. The historical `echo.rating.iphone` and `echo.rating.watch` boards retain their original meanings. No changes were made to App Store Connect.

| Proposed ID | English | Русский | Best score |
|---|---|---|---|
| `santa.journey.v1` | Journey | Путешествие | Sum of best eligible city scores |
| `santa.endless.v1` | Endless Night | Бесконечная ночь | Deliveries in one series |
| `santa.wrist.v1` | Watch Journey | Путешествие на часах | Standalone Watch city scores |

Store the highest integer. Each distinct ordinary victory earns 100,000. A clean run adds 10,000 and `max(0, 9999 − floor(distance / 10))`. Round distance to the nearest 0.001 world unit first. A clean distance of 3,250 gives 119,674. Replaying improves the city record without adding a second completion. In Endless Night, five plus seven completed drops and two before impact give 14.

## Before enabling any board

1. Obtain separate owner approval for external configuration. Confirm the signed entitlements, board IDs and version, higher-is-better ordering, score format, localization and visibility in the sandbox.
2. Confirm an unauthenticated local journey stays local after someone signs in. Test account changes during a submission, offline retry, simultaneous duplicate finishes, a newer personal best, old Watch contexts and a missing service. Confirm a GameKit error leaves the queue pending.
3. Exclude Unhurried, test fixtures, debug runs, autopilot and incomplete journey attempts. A remote session belongs to the phone. A standalone miniature belongs to the watch.
4. Enable only verified IDs in a new build. Confirm successful readback on paired hardware before advertising an online leaderboard.

## Achievement budget

On 28 December 2026 a read-only App Store Connect query for this app returned **25 achievements worth 950 points**. These live values supersede the older branch’s 15 and 970. [Apple’s achievement reference](https://developer.apple.com/help/app-store-connect/reference/game-center/achievements) sets limits of 1,000 total and 100 per achievement. That leaves **50 points** before any changes.

Subject to the owner’s decision, reserve 10 points each for the first, fifteenth and thirtieth distinct city completed under ordinary rules. The three proposed milestones would bring the total to 980 and leave 20 points. No milestone was created or renamed. Recheck the live total before any future allocation. Keep postcard rewards local regardless of Game Center availability and leave historical IDs and artwork intact.
