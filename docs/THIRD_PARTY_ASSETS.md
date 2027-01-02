# Происхождение ресурсов

Дата получения по часам сборочной машины — 2026-12-23.

| Ресурс и автор | Источник | Лицензия и атрибуция | Путь и применение |
|---|---|---|---|
| Oswald, The Oswald Project Authors | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/oswald) | SIL OFL 1.1, Copyright 2016 The Oswald Project Authors. Полный текст OFL.txt рядом со шрифтом, включён в APK | assets/fonts/Oswald.ttf, UI и номера домов |
| Godot 4.8, Godot Engine contributors, Juan Linietsky и Ariel Manzur | [Godot](https://github.com/godotengine/godot/tree/4.8-stable) | MIT, полное уведомление в assets/GODOT_LICENSE.txt и APK | Библиотека экспортного шаблона в APK, редактор и шаблоны за пределами Git |

Модели собраны программно в scripts/world. Иконка nowhere_icon.svg, графика HUD и тексты созданы для проекта. Звуки синтезированы tools/sound.py (NumPy). Материалы используют собственные процедурные карты 512×512 из tools/surfaces.py (NumPy и Pillow). Для запуска игры эти генераторы и библиотеки не требуются. Картинки из задания использованы только для сравнения композиции и палитры. С версии 0.1.2 используются также [девять моделей и текстуры Poly Haven, CC0](assets.md). Перчатка и рукав созданы для проекта.

## Part 02 · интерьер

[Реестр 12 исходников и авторов Poly Haven](assets.md) · [CC0 1.0](part02/LICENSE_SOURCES.txt) · [манифест и SHA-256](part02/manifest.json). Девять моделей используются в квартире №41. Адаптация мебели и материалов выполняется в проекте. Кожаный диван, плеер и военная станция остаются в ветке поставки.

## v0.1.4 Stage 01 Preview · материалы улицы

Проверка 27 декабря 2026 г. [Поставщики, авторство и применение 17 материалов](assets.md) · [лицензии и источники](part03/LICENSE_SOURCES.txt) · [решения по 40 позициям](part03/manifest.json). Условия [Poly Haven](https://polyhaven.com/license) и [ambientCG](https://docs.ambientcg.com/license/) допускают переработку на условиях CC0 1.0. В комплекте APK есть текст CC0 и ссылки на использованные исходники в `assets/EXTERIOR_CC0.txt`. Авторы и издатели указаны добровольно. Материалы с ограниченной доступностью из Sketchfab в игру не перенесены.
