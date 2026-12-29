# Santa’s Time Loop

Santa has one night, a pocket watch and a habit of crossing his own path. Steer the red sleigh close to each ribboned chimney. A silver sleigh soon follows the route you flew, including every pause and detour. The last gift winds the clock back and begins the next city.

One lead reindeer and four pairs pull the sleigh. Each delivery lightens the sack and adds 0.3% of the starting speed for the rest of the city. Rewinding restores both the gifts and the corresponding speed. Steer by Santa’s seat. The reindeer and reins can pass over rooftops safely.

Santa’s Time Loop is the 2.0 update to [ECHO](https://apps.apple.com/app/id6811673094). The 30-city journey replaces the space campaign. The game keeps one-finger steering, time-delayed copies and the paired Watch app. Earlier local results have a separate history in Settings. The old levels, research, shop, upgrades, daily challenges and story archive are retired. All 2.0 flights are ad-free and have no in-app purchases.

## Playing

- **Journey** starts in Rovaniemi. Choose the order of the houses. Lift your finger to stop while the city keeps moving. After a collision you can rewind once or restart.
- **Unhurried** freezes the city when you lift your finger. It allows repeated rewinds and leaves out jet interceptors. Progress earns the same postcards, with separate route records.
- **Endless Night** counts deliveries across a fixed sequence of cities. One collision closes the run. A visit can be resumed from a saved city boundary.
- **Apple Watch** has short standalone routes with at most two copies. Remote controls the full iPhone route. Standalone scores remain separate.

The English and Russian game works offline. Game Center is optional. The 2.0 leaderboard identifiers are proposals and the submission allow-list is empty. See [Game Center](docs/app-store/GAME_CENTER.md).

## Project

Use a Mac with Xcode, the iOS 18 and watchOS 11 SDKs or later, Swift 6 and XcodeGen. The two bundles keep the identifiers `com.sergiiziborov.Echo` and `com.sergiiziborov.Echo.watchkitapp`. The product and scheme names remain Echo and EchoWatch.

```sh
xcodegen generate
xcodebuild -project Echo.xcodeproj -list
xcodebuild -project Echo.xcodeproj -scheme Echo -showdestinations
xcodebuild -project Echo.xcodeproj -scheme EchoWatch -showdestinations
```

Set `IOS_SIM_ID` and `WATCH_SIM_ID` to available simulator IDs from those listings. Use a fresh result path for each run.

```sh
xcodebuild test -project Echo.xcodeproj -scheme Echo \
  -destination "platform=iOS Simulator,id=${IOS_SIM_ID}" \
  -resultBundlePath "build/TestResults-$(date +%s).xcresult"
xcodebuild build -project Echo.xcodeproj -scheme EchoWatch \
  -destination "platform=watchOS Simulator,id=${WATCH_SIM_ID}"
python3 docs/cities/tools/verify.py
```

[Flight rules](Echo/Simulation/Flight) use the same fixed 60 Hz clock on both devices. The [catalog and replay report](docs/cities/README.md) cover all 30 standard routes, 30 Unhurried routes, 30 miniature routes and 20 star detours. [iOS](Echo/Christmas), [watchOS](EchoWatch) and [the wire protocol](Shared/Flight) consume that shared model. The XcodeGen project separates historical regression code from the shipping targets.

## Release material

- [Candidate evidence](docs/santa) and [city references](docs/cities)
- [English and Russian metadata](docs/app-store/LOCALIZATIONS.md) and [review checklist](docs/app-store/REVIEW.md)
- [Website preview](website/README.md), [support](ABOUT.md), [privacy](PRIVACY.md), [terms](TERMS.md) and [repository permissions](LICENSE)

The older media in `docs/app-store/iphone*`, `ipad`, `watch` and `achievements` documents ECHO 1.x. Use only fresh 2.0 captures for the new listing. A TestFlight upload does not publish these drafts or change the price.

## По-русски

Ведите красные сани к крышам с бантом. Подарок падает в дымоход сам, а зажжённое окно отмечает пройденный дом. Через несколько секунд за вами отправятся серебряные сани. Они повторят каждый поворот, поэтому заранее оставьте себе путь между крышами. После последней доставки часы переведут вас в следующий город.

Впереди летит вожак, за ним четыре пары оленей. С каждой доставкой мешок становится меньше, а сани прибавляют 0,3% от начальной скорости до конца города. Отмотка возвращает и подарки, и прежнюю скорость. При поворотах ориентируйтесь на самого Санту. Олени и вожжи могут свободно пролетать над крышами.

В «Путешествии» можно один раз отмотать неудачный полёт. В режиме «Без спешки» при отпускании пальца время останавливается, а число отмоток не ограничено. В «Бесконечной ночи» серия длится до первого столкновения. Прежние результаты ECHO можно посмотреть в настройках, если они были на устройстве перед обновлением.

[Поддержка](mailto:sergii.ziborov@gmail.com) · [Конфиденциальность](website/sources/privacy.ru.md) · [Условия](website/sources/terms.ru.md)
