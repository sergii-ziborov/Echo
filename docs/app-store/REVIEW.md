# App Review preparation · 2.0

**Draft only.** TestFlight distribution and App Store review are separate actions. These notes do not authorize a storefront submission, host change, new listing, contract acceptance, price change, product change or Game Center configuration.

## App identity and links

Use record [6811673094](https://apps.apple.com/app/id6811673094), iOS bundle `com.sergiiziborov.Echo`, and embedded watch bundle `com.sergiiziborov.Echo.watchkitapp`. Confirm the companion link, matching version and build, capabilities and both release icons in the signed archive. Verify the candidate name in App Store Connect. Apple’s [app information reference](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) allows up to 30 characters in each name and subtitle. [Localized drafts](LOCALIZATIONS.md) keep the same name across languages.

Staging paths for the existing host are listed below. They are **proposed destinations**, with no claim that the live host serves the drafts. Keep the previous support and policy paths available. Preserve the live legacy advertising policy and app-ads.txt for old clients independently of the new static site.

| Purpose | English | Russian |
|---|---|---|
| Marketing | [Home](https://echo-survive-your-past.serhiiright.chatgpt.site/) | [Главная](https://echo-survive-your-past.serhiiright.chatgpt.site/ru/) |
| Support | [Support](https://echo-survive-your-past.serhiiright.chatgpt.site/support/) | [Поддержка](https://echo-survive-your-past.serhiiright.chatgpt.site/ru/support/) |
| Privacy | [Privacy](https://echo-survive-your-past.serhiiright.chatgpt.site/privacy/) | [Приватность](https://echo-survive-your-past.serhiiright.chatgpt.site/ru/privacy/) |
| Terms | [Terms](https://echo-survive-your-past.serhiiright.chatgpt.site/terms/) | [Условия](https://echo-survive-your-past.serhiiright.chatgpt.site/ru/terms/) |

## Review Notes · English

Santa’s Time Loop is a major update to ECHO: Survive Your Past. Players still steer with one finger and meet delayed replays of their own path. Thirty cities replace the space campaign. Research, upgrades, daily challenges and the story archive have been retired. Previous local results appear under Settings → ECHO history on devices with compatible old saves. The former levels are no longer playable.

Tap Play. Drag the lead reindeer in the gold ring toward a marked roof. Keep your finger on the roof or fly beyond it so Santa’s sleigh passes overhead. The gift drops automatically. After several seconds, a silver sleigh starts following your earlier route. The final delivery starts the pocket-watch transition automatically. To try Unhurried, open Settings and turn it on before starting a flight. Lift your finger to pause the city. The chapter starts offline without a game account.

All players have ad-free play. The previous Remove Ads purchase is not offered or required in this version. To try the optional Game Center leaderboards, open Records, enable Game Center and sign in. Journey keeps the best scores per city under standard rules. Endless Night counts gifts in one run. Unhurried and standalone Apple Watch scores stay local. The companion watch app has short standalone routes and can control a flight on a paired iPhone.

## TestFlight notes

**English.** On a clean install, fly from Rovaniemi to the next city. Double back after lighting the second house, try Rewind, then finish. Try Unhurried, relaunch after the last gift, and check a Watch route and Remote. Upgrading from ECHO? Check your old history, preferred language, sound and vibration in Settings. Send the city name, device, OS and a short description of any unexpected behavior.

**Русский.** Начните с Рованиеми и долетите до следующего города. После второго подарка развернитесь к первому дому, попробуйте отмотку и завершите полёт. Проверьте режим «Без спешки», перезапуск после последнего подарка, короткий полёт на часах и управление телефоном. Если вы обновили ECHO, проверьте историю, язык, звук и вибрацию в настройках. В отзыве укажите город, устройство, версию системы и что произошло.

## Checks before App Review

| Area | Action |
|---|---|
| Completeness | Run a clean install and an update from the real store build. Test offline, after a forced quit during the clock, on a small phone, both iPad orientations and a physical watch pair. Verify support contact, the privacy link and any in-app links. See [guideline 2.1](https://developer.apple.com/app-store/review/guidelines/#app-completeness). |
| Metadata | Disclose the removal of the old campaign and how to find history. Verify every advertised function in the archive. Use real game footage without test labels or collider overlays. Follow [guideline 2.3](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata). |
| Prior sales | Test paid, goodwill, Remove Ads and free histories. Avoid offering a redundant purchase. Confirm the old product and restore flows remain appropriate for installed 1.x clients. Check [guideline 3.1.1](https://developer.apple.com/app-store/review/guidelines/#in-app-purchase). |
| Pricing | Leave the current price unchanged. The brief suggests US $0.99 if available. Only the owner can decide whether to pursue that option after checking the price point and [Paid Apps prerequisites](https://developer.apple.com/help/app-store-connect/manage-app-pricing/set-a-price/). |
| Originality and rights | Review each final rendering against [the source register](../cities), including contemporary buildings, trademarks, sculptures, third-party sounds and protected light installations. Confirm ownership or permission for the icon, store photos, artwork, music and previews. Follow [4.1 and 5.2](https://developer.apple.com/app-store/review/guidelines/). |
| Privacy | Compare both signed bundles and manifests, required-reason APIs, third-party frameworks, outgoing requests, local migration backup and optional Game Center behavior against [Apple’s disclosures](https://developer.apple.com/app-store/app-privacy-details/). Check previous clients separately. Do not reuse a 1.x questionnaire. |
| Reviews | Verify the neutral Settings link to [write a review](https://apps.apple.com/app/id6811673094?action=write-review) on device. No reward, gate, custom stars or sentiment screening. If adding a prompt, use only the system API. See [guideline 5.6.1](https://developer.apple.com/app-store/review/guidelines/#app-store-reviews). |
| Age | Complete the [current regional questionnaire](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/) from the final build. Assess mild cartoon collisions and a toy jet flying across the route in the final cities, without weapons, injury or blood. Check frequency, user-generated content, chat, advertising, unrestricted web access, contests, gambling, age controls and all mature-content categories. Do not assume an age rating or select Made for Kids merely because Santa appears. |

## Media plan

Lead with real New York gameplay showing the red and silver sleighs. Then show the same roofs before and after delivery, Venice with the seaplane, the open clock and the atlas. Include separate native Watch shots. A short preview can cut from the first delivery in Rovaniemi to a near miss over the harbor, a corrected route and the clock opening on the next city. Use recordings from the actual candidate. Capture a separate continuous cold start through the first copy and the next city on physical hardware. Verify current [App Preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/) before encoding. Historical screenshots and the old space teaser are unsuitable for this update.
