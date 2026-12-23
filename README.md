# Godot Ultimate Development Kit v1.0

Набор для разработки оригинальной игры на Android с Codex и Godot 4.
Цель: OnePlus Ace 6T, 12 ГБ ОЗУ. Не привязан к жанру и не связан с Shutoku Drift.
Локальный baseline: Godot 4.8-stable, GDScript, нейтральная стартовая сцена.
Это не готовая игра и не установка личных Skills в аккаунт: Codex обнаруживает проектные Skills в .agents/skills после загрузки репозитория в его рабочую среду.

## Быстрый старт
1. Распаковать ZIP в **новую отдельную папку**, вместе со скрытыми .agents и .github.
2. Открыть project.godot в Android-редакторе Godot 4.8; нажать Run. Стартовая сцена должна показать Godot Development Kit — Ready.
3. Создать новый приватный GitHub-репозиторий, выполнить docs/termux.md. Подключить этот репозиторий к Codex. Открыть новую задачу в корне проекта.
4. Описать будущую игру, выбрать жанр и создать вертикальный срез. Стартовый экран заменить оригинальной игровой сценой и обновить smoke-тест.
5. Настроить debug-подпись по docs/ci.md для автоматического APK.

## 15 Skills
| Skill | Назначение |
|---|---|
| godot-lead-architect | Архитектура, контракты, жизненный цикл |
| godot-senior-programmer | GDScript, код, механики |
| gameplay-designer | Цикл, баланс, прогрессия |
| graphics-programmer | Шейдеры, освещение, VFX |
| environment-artist | Локации, уровни, композиция |
| technical-artist | Импорт, материалы, LOD, VRAM |
| character-programmer | Движение, камера, анимация |
| game-ai-programmer | NPC, навигация, поведение |
| physics-programmer | Симуляция, столкновения |
| mobile-optimization | Android FPS, память, нагрев |
| ui-ux-designer | HUD, меню, сенсорный ввод |
| audio-designer | Звук, шины, эффекты |
| qa-engineer | Тесты, регрессии, приемка |
| devops-engineer | Git, APK, CI/CD, Termux |
| game-director | Roadmap, контроль результата |

## Как давать задания Codex
Открой именно новый репозиторий; AGENTS.md задает правила. Пример:
> Используй $game-director и $godot-lead-architect. Составь brief игры на основе моей идеи, предложи вертикальный срез. Код пока не меняй.

> Используй $godot-senior-programmer и $qa-engineer. Реализуй [механика] с критериями [критерии]. Проверь импорт, GDScript, smoke и новый тест. Укажи, что нужно тестировать на телефоне.

> Используй $mobile-optimization и $graphics-programmer. Разбери лог профайлера и оптимизируй самый дорогой участок, сохранив визуальное качество. Не утверждай, что FPS вырос, если замера нет.

В зависимости от интерфейса можно выбрать Skill из доступного списка или явно назвать папку и попросить прочитать SKILL.md. Не загружай все 15 для каждого изменения. Skills — инструкции, не отдельные агенты и не повышение мощности модели.

## Проверки
На Linux/CI с установленным Godot 4.8:
    python3 -m pip install PyYAML==6.0.2
    python3 tools/validate_kit.py
    python3 tools/check_project.py

Проверка проходит импорт, парсинг всех .gd, запуск главной сцены и smoke с ожидаемым маркером. В дальнейших версиях дополняй tests/smoke.gd или отдельные тесты, обновляя check_project.py. Headless не доказывает качество рендера, звука, APK и производительность Android.

## Документация
- docs/termux.md — отдельный репозиторий и команды телефона.
- docs/ci.md — сборки, подпись, ограничения GitHub.
- docs/mobile-budget.md — измерения на OnePlus.
- docs/quality-gates.md — приемка релиза и шаблон отчета.
- docs/assets.md — учет лицензий.
- docs/architecture.md — исходные архитектурные решения.
- docs/verification.md — результаты проверки комплекта.

AGENTS.md и .agents/skills распространяются только на этот проект; старый up остается нетронутым. Настройку внешних аккаунтов, подпись и реальное тестирование Android выполняет владелец.
