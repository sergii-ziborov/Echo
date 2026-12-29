# Game Center · 2.0

In **Records → Game Center**, players can opt in, sign in with Apple and open either leaderboard. A new install stays offline until the player opts in. All city and postcard progress remains available locally. Historical ECHO boards retain their original identifiers and scores.

| App Store Connect ID | English | Русский | Best score |
|---|---|---|---|
| `santa.journey.v1` | Journey | Путешествие | Sum of best eligible city scores |
| `santa.endless.v1` | Endless Night | Бесконечная ночь | Deliveries in one series |

Store the highest integer. Each distinct ordinary victory earns 100,000. A clean run adds 10,000 and `max(0, 9999 − floor(distance / 10))`. Round distance to the nearest 0.001 world unit first. A clean distance of 3,250 gives 119,674. Replaying improves the city record without adding a second completion. In Endless Night, five plus seven completed drops and two before impact give 14.

## Eligibility and retry

Both App Store Connect boards use descending integers and retain the best score. [WinterCenter](../../Echo/Christmas/Services/WinterCenter.swift) binds results to the authenticated Game Center player. Earlier offline play is never assigned to a newly signed-in player. Unsent personal bests remain on the device for that player until GameKit confirms them. Unhurried, standalone Watch flights, debug sessions and capture fixtures are excluded. Remote flights use the iPhone account.

App Store ratings are separate. The Settings link opens the App Store. StoreKit controls whether the system prompt appears after a player earns three postcards and returns to the home screen.

## Achievement budget

On 28 December 2026 a read-only App Store Connect query for this app returned **25 achievements worth 950 points**. These live values supersede the older branch’s 15 and 970. [Apple’s achievement reference](https://developer.apple.com/help/app-store-connect/reference/game-center/achievements) sets limits of 1,000 total and 100 per achievement. That leaves **50 points** before any changes.

Subject to the owner’s decision, reserve 10 points each for the first, fifteenth and thirtieth distinct city completed under ordinary rules. The three proposed milestones would bring the total to 980 and leave 20 points. No milestone was created or renamed. Recheck the live total before any future allocation. Keep postcard rewards local regardless of Game Center availability and leave historical IDs and artwork intact.
