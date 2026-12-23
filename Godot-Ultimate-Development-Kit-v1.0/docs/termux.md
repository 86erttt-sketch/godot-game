# Установка на Android (Termux и GitHub)

## 1. Подготовка
Установи Godot 4.8 Android и Termux из официального источника. В Termux:
```bash
pkg update
pkg install git gh unzip python
termux-setup-storage
```
Разреши доступ к общей памяти. Для использования проекта в Godot и Termux он должен быть в доступной обоим папке. Пример ниже распаковывает ZIP в Download/GodotNewGame. Если Android ограничивает доступ к Download, выбери другую общую папку, доступную редактору. Не используй ~/drift, не запускай старый up.
```bash
cd ~/storage/downloads
mkdir GodotNewGame
unzip Godot-Ultimate-Development-Kit-v1.0.zip -d GodotNewGame
cd GodotNewGame/Godot-Ultimate-Development-Kit-v1.0
ls -a
```
Если mkdir сообщает, что папка существует, остановись и выбери новое имя. Если ZIP был скачан под другим именем, подставь фактическое имя. Важно: .agents, .github, .godot-version должны присутствовать.

## 2. Создание отдельного GitHub-репозитория
Выполни из папки с project.godot:
```bash
git init -b main
git config core.filemode false
git add .
git commit -m "Initialize Godot Ultimate Development Kit"
gh auth login
```
При необходимости Git попросит локальное имя/e-mail: задай git config user.name и git config user.email со своими значениями. Авторизуй gh через браузер/устройство, никому не отправляй токен.
```bash
gh repo create godot-new-game --private --source=. --remote=origin --push
```
Используй уникальное имя. Если репозиторий уже создан, вместо gh repo create укажи его точный URL через git remote add origin и git push -u origin main. Не связывай с Shutoku Drift. GitHub может ограничивать создание workflows выбранным токеном; при необходимости gh auth refresh -s workflow. Просмотри настройки Actions репозитория.

## 3. Подключение редактора и Codex
В Godot Project Manager импортируй project.godot из общей папки (Download/GodotNewGame/Godot-Ultimate-Development-Kit-v1.0), запусти сцену. Разрешения Godot на доступ к папке зависят от Android. В Codex выбери новый GitHub-репозиторий; после работы примени/слей предложенную ветку или PR в main. Команды Termux получают только то, что уже попало в GitHub. Если Codex не подключен к репозиторию, автоматической отправки нет.

## 4. Установить команды
```bash
bash tools/install_termux.sh
```
Создает только g-команды в PREFIX/bin и конфиг ~/.config/gudk/project. Отказывается перезаписывать чужие одноименные команды и смену ранее настроенного проекта. Команда up не меняется.
| Команда | Что делает |
|---|---|
| gup | Только fast-forward pull из текущей upstream ветки, грязный checkout блокируется |
| gpush | Push уже сделанных коммитов; грязный checkout блокируется |
| gbuild | Запуск android.yml на текущей ветке после проверки совпадения HEAD с origin |
| gstatus | Статус Git и список последних Android-сборок |
| glogs RUN_ID | Лог конкретного запуска |
| ginstall RUN_ID | Скачивание APK указанной успешной сборки, SHA256 и открытие установщика |
| grollback SHA | Создание отдельной ветки с указанным коммитом; исходная ветка сохраняется |

Перед gup закрой запущенный проект Godot, чтобы редактор не перезаписал сцены. После обновления открой его заново. Локальные правки коммить отдельно после просмотра git diff и git status; не используй git add . без проверки. Если pull сообщает конфликт, не удаляй файлы: сохрани изменения, разберись с ветками. grollback — отдельная ветка, позже git switch main вернет основную ветку. Перед ginstall нужен успешный Android run и настроенная подпись.

## 5. Проверка на телефоне
Открой игру в Godot, проверь старт. Для APK:
```bash
gstatus
ginstall 123456789
```
Заменить число фактическим ID. Android запросит разрешение устанавливать APK из Termux или файлового менеджера; подтвердить вручную. ginstall не обещает, что Android установил приложение.
При ошибке подписи не удаляй установленную игру и данные автоматически — проверь пакет и ключ. Внешнее хранилище не поддерживает все Unix-права и symlink; при проблемах создай Git checkout в приватном каталоге Termux и согласуй отдельную синхронизацию в общую папку редактора. Не запускай Linux x86_64 Godot из Termux ARM64; CI и Android Godot выполняют разные роли.

## Удалить только g-команды
Просмотри их содержимое, убедись, что они принадлежат GUDK. Удали конкретные файлы gup, gpush, gbuild, ginstall, glogs, gstatus, grollback и ~/.config/gudk/project. Не удаляй up, репозиторий или игровой проект.
