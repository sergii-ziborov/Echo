# Santa’s Time Loop · исходники графики

Скрипты Blender строят собственные геометрические модели из дерева, стекла, снега, ткани и окрашенного металла. Общая ортографическая камера, палитра, мягкий свет, материалы и генератор домов находятся в [winter.py](../scripts/art/winter.py). Для Рованиеми, Нью-Йорка, мастерской и иконки используется [town.py](../scripts/art/town.py). Остальные города описаны в [landmarks.py](../scripts/art/landmarks.py). Рендеры проверены с Blender 5.3.1. Воспроизводить из корня рабочего дерева.

```sh
for pass in slice buildings stable sites cities hero icon; do
  /Applications/Blender.app/Contents/MacOS/Blender -b -t 4 -P scripts/art/winter.py -- "$pass" || exit 1
done
cp Echo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png EchoWatch/Assets.xcassets/AppIcon.appiconset/AppIcon.png
xcodegen generate
```

В каталогах городов лежат рецепты сборки. Исходная геометрия, контрольные маршруты, описания мест и список архитектурных ориентиров хранятся в [docs/cities](../docs/cities). Полотно улиц, река и тени создаются в TownPainting.swift. В FlightActors.swift разделены освещение, край снега, подарки и корпус саней. В CityFinale.swift задаются местные световые и движущиеся детали. Один источник экспорта для нескольких городов позволяет повторить отрисовку без копирования общего кода.

[Лист тридцати сцен](../docs/santa/contact.jpg) составлен из текстур живой сцены SpriteKit на симуляторе. Ни один снимок не подменяет геометрию приложения. Примеры для сравнения — [до](../docs/santa/screens/rov-before.jpg) и [после](../docs/santa/screens/rov.jpg).
