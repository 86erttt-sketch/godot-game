# GitHub Actions: проверка и APK

- check.yml запускается на push, PR и вручную; устанавливает закрепленный Godot (.godot-version), проверяет комплект и игру.
- android.yml запускается на push в main или вручную. Использует Ubuntu, Java 17, Android SDK и официальные Godot export templates той же версии. Собирает ARM64 debug APK без Gradle. Публикует SHA256, commit SHA и package info рядом с APK.
- Требуется доступ к GitHub releases, SDK, Actions, квота и разрешения. Настройки Android SDK могут меняться при смене Godot. Официальные Actions используют major tags; для более строгой защиты закрепи доверенные commit SHA и проверяй хэши загрузок по официальным release checksums.
- Android workflow намеренно блокирует экспорт при отсутствии ключа, чтобы не создавать каждый раз новую подпись. Для первого использования настрой три секрета.

## Постоянная debug-подпись
Используй уникальный **тестовый** ключ, не production/release key. Создай один раз, например в Termux:
```bash
pkg install openjdk-17
umask 077
mkdir -p ~/.config/gudk
keytool -genkeypair -keystore ~/.config/gudk/debug.keystore -storetype JKS -alias gudkdebug -keyalg RSA -keysize 2048 -validity 3650 -dname "CN=GUDK Debug"
```
Введи пароль интерактивно; пароль ключа должен совпадать с паролем хранилища. Не коммить ключ и пароль. Храни резервную копию ключа в защищенном месте. Если OpenJDK недоступен в Termux, создай ключ на доступном доверенном JDK 17.
Из корня нового репозитория:
```bash
base64 -w0 ~/.config/gudk/debug.keystore | gh secret set DEBUG_KEYSTORE_B64
gh secret set DEBUG_KEY_ALIAS --body gudkdebug
gh secret set DEBUG_KEY_PASSWORD
```
В последней команде ввести пароль интерактивно. Не передавай его в командной строке. GitHub Secrets доступны в workflow на доверенной ветке; не запускай APK workflow с неизвестным кодом. Debug APK предназначен для тестирования, не для Google Play.
До первого push можно настроить секреты после создания репозитория; первый Android run без секретов закономерно завершится ошибкой. После настройки запусти gbuild.

## Параметры экспорта
Пакет com.nowhere.belowzero, версия 0.1.4 Stage 01 Preview, код 5, ARM64. Сохраняйте идентификатор и ключ для обновлений.
Секреты не должны появляться в export_presets.cfg; Godot использует переменные окружения при экспорте.

## Смена версии движка
Обновляй .godot-version, features проекта, установленные редакторы и шаблоны одновременно, сверяй SDK и прогоняй тесты на чистом checkout. В kit закреплена 4.8-stable, а не произвольная latest.

## Официальные источники
- https://developers.openai.com/codex/skills/
- https://developers.openai.com/api/reference/cli/
- https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- https://github.com/godotengine/godot-builds/releases
- https://cli.github.com/manual/gh_run_download

## Проверка кандидата

После экспорта и проверки подписи Android workflow сравнивает `commit.txt` с ревизией checkout, сверяет пакет, код, версию и единственную ABI по `aapt2`, проверяет `SHA256SUMS` и запускает `python3 tools/check_part3.py dist/game-debug.apk`. При смене версии обновляйте значения также в этом шаге и в `tools/validate_kit.py`. Экспорт остаётся доступен через ручной запуск на доверенной ветке и после push в main.
