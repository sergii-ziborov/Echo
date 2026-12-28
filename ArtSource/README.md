# Santa’s Time Loop · исходники графики

Скрипты Blender строят собственные геометрические модели из дерева, стекла, снега, ткани и окрашенного металла. Общая ортографическая камера, палитра, мягкий свет и материалы находятся в [winter.py](../scripts/art/winter.py). [miniatures.py](../scripts/art/miniatures.py) строит сани, персонажей, авиацию, подарки и жилые дома. [heirlooms.py](../scripts/art/heirlooms.py) создаёт вязаную рукавицу и эмалевую крышку часов. Для Рованиеми, Нью-Йорка, мастерской и иконки используется [town.py](../scripts/art/town.py). Остальные города описаны в [landmarks.py](../scripts/art/landmarks.py). Рендеры проверены с Blender 5.3.1. Воспроизводить из корня рабочего дерева.

## Игровые модели

```sh
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
"$BLENDER" -b -t 4 -P scripts/art/winter.py -- models
"$BLENDER" -b -t 4 -P scripts/art/winter.py -- heirlooms
```

Проход `models` создаёт 19 прозрачных PNG в `Shared/Art`. Для выборочного экспорта укажите `team` (красная и серебряная упряжки, коробка), `buildings` (четыре заснеженных дома до и после доставки), `warm` (два состояния глинобитного дома) или `aviation` (четыре воздушных судна). Нос саней и самолёта направлен вправо. Пары окон сняты с одной камеры для плавного перехода.

Проход `heirlooms` создаёт два файла для iOS в `Echo/Christmas/Flight/Art`. Для отдельного рендера доступны `mitten` (512 × 512, пальцы вверх, большой палец справа) и `lid` (768 × 768, крышка по центру, диаметр 90% ширины холста). Чтобы проверить любой из этих проходов до замены ресурсов, задайте переменную окружения `SANTA_ART_OUTPUT="$PWD/build/art-preview"` перед командой Blender.

## Остальная графика

```sh
for pass in slice cities hero icon; do
  /Applications/Blender.app/Contents/MacOS/Blender -b -t 4 -P scripts/art/winter.py -- "$pass" || exit 1
done
cp Echo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png EchoWatch/Assets.xcassets/AppIcon.appiconset/AppIcon.png
xcodegen generate
```

Проход `slice` также пересобирает снежные дома, упряжки и авиацию. Для отдельных ориентиров Рованиеми и Нью-Йорка используйте `sites`.

В каталогах городов лежат рецепты сборки. Исходная геометрия, контрольные маршруты, описания мест и список архитектурных ориентиров хранятся в [docs/cities](../docs/cities). Полотно улиц, река и тени создаются в TownPainting.swift. В FlightActors.swift разделены освещение, край снега, подарки и корпус саней. В CityFinale.swift задаются местные световые и движущиеся детали. Один источник экспорта для нескольких городов позволяет повторить отрисовку без копирования общего кода.

[Лист тридцати сцен сборки 32](../docs/santa/32/cities.jpg) составлен из кадров SpriteKit на симуляторе. В [LivingTown.swift](../Echo/Christmas/Flight/LivingTown.swift) находятся улицы и движущиеся детали, в [SleighWake.swift](../Echo/Christmas/Flight/SleighWake.swift) — след полозьев и частицы света.

Для Apple Watch фоны экспортируются из iOS без игровых объектов. Запустите симулятор iPhone с установленной актуальной сборкой Debug, укажите его UUID в переменной `IOS_SIM_ID` и выполните команды из корня проекта.

```sh
bash scripts/art/watch_plates.sh
xcodegen generate
```

Скрипт проверяет, что все 30 файлов созданы заново. Дома с подарками, сани и воздушное движение добавляет сцена watchOS.
