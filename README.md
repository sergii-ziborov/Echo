# Santa’s Time Loop

Santa has one night to deliver every gift. Tilly, the elf who keeps his pocket watch running, has found a way to borrow a minute. There is a catch. Each borrowed minute puts a silver copy of Santa back on the route you just flew.

**Drag the reindeer in the pulsing gold ring.** Lead the team over a ribboned roof and keep going until Santa’s sleigh crosses it. You can also hold your finger on the roof while the leader flies ahead. Santa tosses a parcel from the sack and the windows light up. Watch the two clocks on each silver team. Keep your leader clear of the silver leader and Santa clear of his silver double. The other eight reindeer can pass through the copy safely.

One leader and four pairs pull each sleigh. Every delivery lightens Santa’s sack and adds 0.3% of the starting speed for the rest of the city. Rewinding restores both the gifts and the corresponding speed.

Santa’s Time Loop is the 2.0 update to [ECHO](https://apps.apple.com/app/id6811673094). The 30-city journey replaces the space campaign. The game keeps one-finger steering, time-delayed copies and the paired Watch app. Earlier local results have a separate history in Settings. The old levels, research, shop, upgrades, daily challenges and story archive are retired. The US App Store price is **$0.99**. Version 2.0 contains no ads, ad SDKs or in-app purchases.

## Playing

- **Journey** starts in Rovaniemi. Choose the order of the houses. Lift your finger to coast briefly to a stop while the city keeps moving. After a collision you can rewind once or restart.
- **Unhurried** freezes the city when you lift your finger. It allows repeated rewinds and leaves out jet interceptors. Progress earns the same postcards, with separate route records.
- **Endless Night** opens after all 30 postcards. Players with a saved run or a previous Endless Night score keep access. Every three cities the level increases. The tempo rises from 100% to 147% by level 10, then stays there while the level and score continue to grow. A crash ends the run. Save and exit between cities to keep your score and pace.
- **Apple Watch** has short standalone routes with at most two copies. Remote controls the full iPhone route. Standalone scores remain separate.

Start sharp turns a little early. Let all four pairs and Santa’s sleigh clear passing aircraft. In Prague, Lucerne, Istanbul, Tokyo and New York, a helicopter circles back before leaving the city.

Collect a star for a short burst of speed. Milk protects the team from one collision. A gingerbread cookie delivers a gift when the sleigh just misses the roof. The first flight shows where to drag, how to deliver, and how to read the two clocks on a silver team. Reduce Motion keeps the steering ring steady.

Ten medals light up at the edge of the screen as you earn them. Tap **Medals** in Records to see the goals. Medals stay on this device, including after a Journey reset.

The game works offline in English and Russian. Enable **Records → Game Center** to compete in Journey and Endless Night. Only eligible scores earned while signed in count. Watch and Unhurried records stay on the device. [Leaderboard rules and IDs](docs/app-store/GAME_CENTER.md).

Replay the opening film from the storybook. In Settings, **Rate the game** opens the App Store review page. After you earn at least three postcards and return home, the game can ask Apple to show its rating prompt once per app version.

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

- [App Store header, search artwork and localized screenshots](docs/santa/store/README.md)
- [Build and review history](docs/santa/status.md) and [city references](docs/cities)
- [English and Russian metadata](docs/app-store/LOCALIZATIONS.md) and [review checklist](docs/app-store/REVIEW.md)
- [Website preview](website/README.md), [support](ABOUT.md), [privacy](PRIVACY.md), [terms](TERMS.md) and [repository permissions](LICENSE)

The creative assets, achievements and device galleries under `docs/app-store/` are archived ECHO 1.x material.

## По-русски

Эльф-часовщица Тилли подарила Санте ещё одну минуту. Теперь он успеет разнести подарки, но по его следу летят серебряные упряжки из прошлого.

**Тяните за оленя в золотом круге.** Ведите упряжку дальше за крышу с подарком или задержите палец на крыше. Когда над домом окажутся сани, Санта бросит подарок из мешка, и в окнах загорится свет. У каждой упряжки девять оленей. Два циферблата на серебряной упряжке отмечают опасные точки. Вожаку нужно разминуться со своим двойником, а Санте — со своим. Остальные восемь оленей могут пролетать сквозь копию.

С каждой доставкой мешок становится меньше, а сани прибавляют 0,3% от начальной скорости до конца города. Отмотка возвращает и подарки, и прежнюю скорость. Звезда ненадолго ускоряет полёт, молоко защищает от одного столкновения, а пряник помогает при небольшом промахе мимо крыши.

Игра стоит **0,99 доллара США** на американской витрине. В версии 2.0 нет рекламы и встроенных покупок. В «Рекордах» можно включить Game Center для «Путешествия» и «Бесконечной ночи». Оставить отзыв можно в настройках. Мультфильм с Тилли, Сантой и оленями доступен в книге на главном экране.

Начинай резкий поворот чуть заранее. Если отпустить палец, сани ещё немного пролетят по инерции. Самолёт или вертолёт может задеть любого оленя или сами сани. В Праге, Люцерне, Стамбуле, Токио и Нью-Йорке вертолёт делает круг перед вылетом из города.

В «Путешествии» можно один раз отмотать неудачный полёт. В режиме «Без спешки» при отпускании пальца время останавливается, а число отмоток не ограничено. «Бесконечная ночь» открывается после 30 открыток. Если уже есть рекорд или сохранённая серия, доступ останется. Каждые три города уровень повышается. К десятому уровню темп достигает 147%, дальше растут уровень и счёт. Первая авария завершает серию. Между городами можно сохранить серию и выйти.

Десять медалей загораются сбоку во время полёта. Чтобы увидеть условия, нажмите «Медали» в «Рекордах». Медали сохраняются на устройстве даже после сброса Путешествия. Прежние результаты ECHO можно посмотреть в настройках, если они были на устройстве перед обновлением.

[Обложки и скриншоты App Store](docs/santa/store/README.md) · [Сборки и проверка Apple](docs/santa/status.md)

[Поддержка](mailto:sergii.ziborov@gmail.com) · [Конфиденциальность](website/sources/privacy.ru.md) · [Условия](website/sources/terms.ru.md)
