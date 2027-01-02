# Ресурсы GUDK

Единый [реестр происхождения и лицензий](THIRD_PARTY_ASSETS.md) включает игровые ресурсы, движок и пути к генераторам. При добавлении материала зафиксируйте автора, ссылку, права, назначение, путь, дату получения и обязательную атрибуцию.

## Северный-17 · Part 01

Источник — [Poly Haven](https://polyhaven.com/license), лицензия [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Файлы из поставки e6aee7171a3743fa88ac3985690aecea5faf5427 проверены 2026-12-23 по часам среды. [Манифест поставщика](part01/manifest.json) содержит SHA-256, URL и имена каждого файла. [Условия](part01/LICENSE_SOURCES.txt). Для пути в игре замените models/категория/ на assets/third_party/polyhaven/. Геометрия, BIN и JPG сохранены побайтно. Настройка материалов и сборка предметов происходят в проекте.

| Модель | Автор | Карты | Треугольники источника |
|---|---|---|---:|
| [covered_car](https://polyhaven.com/a/covered_car) | MP | 1k | 12592 |
| [dry_branches_medium_01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers | 1k | 16803 |
| [industrial_wall_lamp](https://polyhaven.com/a/industrial_wall_lamp) | Kuutti Siitonen | 1k | 4446 |
| [metal_trash_can](https://polyhaven.com/a/metal_trash_can) | GurJas Studios | 1k | 13960 |
| [painted_wooden_bench](https://polyhaven.com/a/painted_wooden_bench) | Kirill Sannikov | 1k | 630 |
| [cardboard_box_01](https://polyhaven.com/a/cardboard_box_01) | Rahul Chaudhary | 1k | 16952 |
| [metal_stool_02](https://polyhaven.com/a/metal_stool_02) | Ulan Cabanilla | 1k | 6532 |
| [wooden_broom](https://polyhaven.com/a/wooden_broom) | Balen | 1k | 14258 |
| [signal_flashlight](https://polyhaven.com/a/signal_flashlight) | Jiří Ptáček | 2k | 9730 |

## Квартира №41 · Part 02

Поставка [9b0677d](https://github.com/86erttt-sketch/godot-game/tree/9b0677dd20aa93f1208763f8f8e65af0c7113a7c/asset_inbox), 24.12.2026. [CC0 1.0](part02/LICENSE_SOURCES.txt), Poly Haven. [Пути и контрольные суммы оригиналов](part02/manifest.json). Каталоги размещённых моделей перенесены без изменений из models/категория/ в assets/third_party/polyhaven/. [Применение в игре и производная геометрия](part02_realism_performance.md).

| Модель | Авторы | Треугольники | Статус |
|---|---|---:|---|
| [alarm_clock_01](https://polyhaven.com/a/alarm_clock_01) | Yann Kervran, James Ray Cock | 8985 | В игре |
| [ceramic_pot](https://polyhaven.com/a/ceramic_pot) | Aron Łyczek | 3592 | В игре |
| [desk_lamp_arm_01](https://polyhaven.com/a/desk_lamp_arm_01) | Yann Kervran, Kuutti Siitonen | 24102 | В игре |
| [painted_wooden_cabinet_02](https://polyhaven.com/a/painted_wooden_cabinet_02) | Kirill Sannikov | 966 | В игре |
| [painted_wooden_chair_02](https://polyhaven.com/a/painted_wooden_chair_02) | Kirill Sannikov | 1246 | В игре |
| [sofa_02](https://polyhaven.com/a/sofa_02) | Kirill Sannikov | 2728 | Только проверка |
| [vintage_electric_kettle](https://polyhaven.com/a/vintage_electric_kettle) | SV Garip | 14838 | В игре |
| [wooden_bookshelf_worn](https://polyhaven.com/a/wooden_bookshelf_worn) | Ulan Cabanilla | 10106 | В игре |
| [wooden_cutting_board](https://polyhaven.com/a/wooden_cutting_board) | Kuutti Siitonen | 3520 | В игре |
| [wooden_table_02](https://polyhaven.com/a/wooden_table_02) | Serhii Khromov | 196 | В игре |
| [cassette_player](https://polyhaven.com/a/cassette_player) | Oday Abuzaeed | 4830 | Только проверка |
| [vintage_radio_transceiver](https://polyhaven.com/a/vintage_radio_transceiver) | Mateusz Sadek | 42350 | Только проверка |

## Северный-17 · v0.1.4 Stage 01 Preview

Поставка проверена 27 декабря 2026 г. Из 28 полученных позиций 17 участвуют в материалах. Для них действует [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). [Реестр с хешами и лицензиями](part03/manifest.json) связывает номера со списком [исходных файлов](part03/source_inventory.json) и [производными картами](part03/bake.json). В таблице приведены имена материалов из `assets/materials/exterior/`.

| № | Источник | Автор или издатель | Материалы |
|---|---|---|---|
| 02 | [Snow 03](https://polyhaven.com/a/snow_03) | Rob Tuytel | ruts, pavement, powder |
| 06 | [Road Damaged](https://polyhaven.com/a/road_damaged) | Dimitrios Savva | ruts, pavement |
| 08 | [Precast Concrete Wall](https://polyhaven.com/a/precast_concrete_wall) | Dimitrios Savva | panels |
| 09 | [Grey Plaster 03](https://polyhaven.com/a/grey_plaster_03) | Rob Tuytel | panels, render |
| 10 | [Red Bricks 04](https://polyhaven.com/a/red_bricks_04) | Rob Tuytel | redbrick |
| 14 | [Rusty Metal 05](https://polyhaven.com/a/rusty_metal_05) | Amal Kumar | wear |
| 15 | [Painted Worn Brick](https://polyhaven.com/a/painted_worn_brick) | Dimitrios Savva | paintbrick |
| 16 | [Corrugated Iron 02](https://polyhaven.com/a/corrugated_iron_02) | Jenelle van Heerden, Sergej Majboroda | sheet |
| 18 | [Snow 006](https://ambientcg.com/a/Snow006) | ambientCG | ruts, pavement |
| 22 | [Asphalt 021](https://ambientcg.com/a/Asphalt021) | ambientCG | ruts, pavement |
| 24 | [Concrete 031](https://ambientcg.com/a/Concrete031) | ambientCG | pavement, cement |
| 29 | [Ice 002](https://ambientcg.com/a/Ice002) | ambientCG | ruts, pavement |
| 35 | [Planks 001](https://ambientcg.com/a/Planks001) | ambientCG | boards |
| 38 | [Dirty Concrete](https://polyhaven.com/a/dirty_concrete) | Rob Tuytel | panels, base |
| 39 | [Leaking 001](https://ambientcg.com/a/Leaking001) | ambientCG | panels |
| 40 | [Leaking 009](https://ambientcg.com/a/Leaking009) | ambientCG | panels, base |
| 78 | [Snow 04](https://polyhaven.com/a/snow_04) | Rob Tuytel | ruts, pavement |

У ambientCG в поставке указан издатель. Личного авторства архивы не сообщают. Две текстуры окон созданы специально для игры с помощью `tools/bake_glazing.py`. Остальные игровые карты этапа запекаются из проверенных исходников через `tools/bake_exterior.py`. Оригинальные файлы и промежуточные каталоги в сборку не входят.

Ресурсы 11, 12, 32, 34, 37, 42, 52, 53, 55, 76 и 77 остались в поставке. [Аудит моделей и HDRI](part03/source_audit.md) описывает замечания к материалам и геометрии. Для 12 недоступных позиций хранятся только метаданные.
