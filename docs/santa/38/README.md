# Santa’s Time Loop · 2.0.0 (38)

29 декабря 2026 года в 12:39 по Иерусалиму сборка 38 из коммита [`304a537`](https://github.com/sergii-ziborov/Echo/commit/304a537803e92142fcfb1b9b195d0d6078e576a2) заменила сборку 37 в [App Review](https://appstoreconnect.apple.com/apps/6811673094/distribution/ios/version/inflight). [Проверка заявки](review.txt) подтвердила статус `WAITING_FOR_REVIEW` и ручной выпуск `MANUAL` на момент отправки.

[Сборка доступна группе Keepers в TestFlight](https://appstoreconnect.apple.com/apps/6811673094/testflight/ios/8f8a7070-7e12-46c4-945b-19c9bf58e7cf). Apple приняла [загрузку](upload.txt) и [завершила обработку](testflight.txt).

## Полёт

Вожак первым входит в поворот, за ним следуют четыре пары оленей. Санта переносит вес при разгоне и торможении. Сани следуют за ближней парой. При отмотке движения восстанавливаются по пройденному пути. На резком развороте у края карты вожак может на мгновение выйти за границу экрана.

[Упряжка крупным планом](../motion/team.mp4) · [Полный маршрут в Страсбурге](../motion/flight.mp4) · [Apple Watch](../motion/watch.png)

## Проверки

Прошли [56 тестов игры](tests.txt) и [два теста интерфейса](ui-tests.txt). В [подписанном пакете](package.txt) проверены оба приложения, права Game Center, карты и размеры всех десяти атласов анимации.
