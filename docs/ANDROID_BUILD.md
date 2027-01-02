# Android ARM64 · 0.1.4 Stage 01 Preview

Пакет com.nowhere.belowzero, код 5. Landscape, Godot Mobile, Vulkan, запуск без сети. Сборка без Gradle. Для неё достаточно готовых шаблонов движка. Для пересборки native-кода понадобятся также NDK и CMake по [документации Godot 4.8](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html).

## Локальная сборка
1. Установите Linux x86_64 Godot 4.8-stable, Python 3.12 с PyYAML 6.0.2, OpenJDK 17 (в облаке проверен также 21), OpenSSL, unzip. Установите export templates **4.8.stable** через управление шаблонами Godot. Сверьте архив с SHA512-SUMS.txt релиза.
2. Установите Android SDK с platform-tools, cmdline-tools/latest, платформой 36 и build-tools 36.1.0. Примите условия Android SDK. Настройте JAVA_HOME, ANDROID_HOME и соответствующие пути Java SDK и Android SDK в Editor Settings → Export → Android.
3. Из корня Git выполните команды ниже. Для постоянной тестовой подписи передайте через защищённое окружение GODOT_ANDROID_KEYSTORE_DEBUG_PATH, GODOT_ANDROID_KEYSTORE_DEBUG_USER и GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD.

```bash
python3 tools/validate_kit.py
python3 tools/check_project.py
mkdir -p dist
godot --headless --path . --export-debug Android "$PWD/dist/game-debug.apk"
adb install -r dist/game-debug.apk
```

Для adb требуется авторизованное устройство с включённой отладкой. Можно перенести APK в Download и открыть системным установщиком. Разрешение установки неизвестных приложений выдаётся выбранному источнику. При другой подписи Android отклонит обновление. Сохраните данные до любых действий с установленной версией.

## CI
В GitHub Actions выберите Android debug APK → Run workflow на доверенной ветке. Автоматический запуск при push в main. Скачайте gudk-debug-apk, проверьте commit.txt, package.txt и SHA256SUMS. Срок хранения 14 дней. Workflow проверяет подпись, код 5, версию 0.1.4, ABI, SHA коммита, текстуры и лицензии. Инструкция по обновлению поверх 0.1.3 и тесту на телефоне приведена в [QA этапа 01](QA_v0.1.4_stage01.md). Подробности в [ci.md](ci.md) и [termux.md](termux.md).

В 4.8 экспортёр без Gradle пропускает отдельный themed_icon.xml и при необходимости подменяет icon.xml его содержимым. Поэтому aapt2 может сообщить о несуществующей ссылке на themed_icon.xml. Основной icon.xml проверяется отдельно. Отображение тематической иконки зависит от лаунчера и требует проверки на телефоне.
