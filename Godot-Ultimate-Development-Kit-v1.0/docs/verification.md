# Проверка GUDK v1.0 — 23.12.2026
Проверено на Linux, Godot 4.8.stable.official.6b1d9928d, Python 3 и PyYAML.

| Проверка | Статус | Доказательство |
|---|---|---|
| Структура и YAML frontmatter | PASS | 15 имен, YAML, описания и контроль качества |
| GitHub workflow YAML | PASS (синтаксис) | Разбор PyYAML BaseLoader, обязательные поля |
| Bash | PASS | bash -n для 3 shell scripts |
| Godot import | PASS | --headless --import, exit 0 |
| GDScript | PASS | --check-only для main.gd и smoke.gd |
| Главная сцена | PASS | --quit-after 60, GUDK_BOOT_READY |
| Smoke | PASS | GUDK_SMOKE_PASS, exit 0 |
| Termux-команды (симуляция) | PASS | Временные HOME/PREFIX, реальный Git и локальный bare repo; gh и Android installer заменены mock |
| Защита данных | PASS (симуляция) | Чужой gup не перезаписан, старый up сохранен, грязное дерево блокировано, rollback в отдельную ветку |
| Доставка сборки (симуляция) | PASS | Успешный run, checksum, mock installer; неуспешный run и неверный ID отклонены |
| GitHub Actions исполнение | NOT RUN | Нет доступа к отдельному GitHub-репозиторию и signing secrets |
| Реальный APK | NOT RUN | Нужны Android SDK/export templates и тестовый ключ |
| Реальный телефон, FPS, GPU, звук | NOT RUN | Требуется OnePlus Ace 6T; headless не показывает рендер |
| Автоактивация Skills в Codex | NOT RUN | Требуется подключить новый репозиторий к Codex |
| Целостность ZIP | PASS после упаковки | Проверка CRC всех элементов и извлеченной структуры |

Комплект — рабочий стартовый каркас, не готовая игра. CI-шаблоны требуют первичной настройки. Целевой FPS не гарантирован. Никаких изменений в Shutoku Drift не выполнялось.
