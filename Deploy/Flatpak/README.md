# Публикация приложения в Flathub

Если вдруг ты, мой дорогой автор, за истечением столь длительного промежутка времени забыл что такое flatpak и flathub, то я с радостью тебе напомню :)

Flatpak - это технология установки и запуска приложений на Linux. А Flathub - это магазин приложений в формате flatpak.

В текущей папке находятся несколько важных файлов:

`io.github.andreyabdulkayumov.CoreBus.yaml` - манифест сборки. flatpak-builder читает его, чтобы собрать приложение.

`io.github.andreyabdulkayumov.CoreBus.metainfo.xml` - описание, которое будет отображено на странице приложения в Flathub.

`io.github.andreyabdulkayumov.CoreBus.desktop` - файл с информацией о запуске и отображении приложения в системе.

`flathub.json` - настройка инфраструктуры сборки.

`generate-nuget-sources.sh` - скрипт для генерации файла `nuget-sources.json`. Он является удобной оберткой и использует стандартный flatpak-dotnet-generator.py, который рекомендует использовать официальная документация.

### 1. Обновление хэша коммита

Flatpak Builder берёт исходники приложения из заданного коммита. Поэтому нужно указать хеш нового коммита в поле commit манифеста сборки.

### 2. Локальная проверка сборки

Посмотреть [инструкцию по локальной установке](./local/README.md). Установить локально, проверить и приступить к следующим шагам.

### 3. Подготовка ветки заявки

На GitHub сделайте форк `flathub/flathub`, сняв флажок **Copy the master branch only**. На Linux с установленными Flatpak и Git откройте терминал в корне CoreBus. Подставьте свой логин GitHub, затем создайте ветку от `new-pr`.

```bash
GITHUB_USER='ваш-логин'
APP_ID='io.github.andreyabdulkayumov.CoreBus'
FLATHUB_DIR="$PWD/../flathub-submission"

git clone --branch new-pr "https://github.com/$GITHUB_USER/flathub.git" "$FLATHUB_DIR"
git -C "$FLATHUB_DIR" switch -c corebus-submission
```

Поместите манифест, `flathub.json` и сгенерированный `nuget-sources.json` в корень форка. В заявку входят только файлы упаковки. Исходники CoreBus, иконка и метаданные загружаются из опубликованного релиза. [Порядок подачи заявки](https://docs.flathub.org/docs/for-app-authors/submission#submission-pr)

### 4. Соберите и проверьте кандидат на публикацию

Из корня CoreBus установите тестовую сборку по основному манифесту `Deploy/Flatpak/io.github.andreyabdulkayumov.CoreBus.yaml`.

```bash
bash Deploy/Flatpak/local/install-local.sh
flatpak run --user "$APP_ID//test"
```

Скрипт использует `org.flatpak.Builder` для проверки манифеста, сборки в песочнице и проверки итогового OSTree-репозитория. После успешной проверки он устанавливает ветку `test` из этого репозитория.

Проверьте запуск, сохранение настроек, TCP и последовательный порт со штатными разрешениями пакета. [Сборка и проверка по инструкции Flathub](https://docs.flathub.org/docs/for-app-authors/submission#build-and-install)

### 5. Отправьте заявку на ревью

Добавьте манифест, `flathub.json` и `nuget-sources.json`. Проверьте, какие файлы подготовлены к коммиту.

```bash
git -C "$FLATHUB_DIR" add -- "$APP_ID.yaml" flathub.json nuget-sources.json
git -C "$FLATHUB_DIR" diff --cached --name-only
```

Введите своё сообщение коммита в редакторе Git и отправьте ветку в форк.

```bash
git -C "$FLATHUB_DIR" commit
git -C "$FLATHUB_DIR" push -u origin corebus-submission
```

В интерфейсе GitHub откройте pull request из своей ветки `corebus-submission` в `flathub/flathub:new-pr`. Используйте формат заголовка `Add <ID приложения>`, сохраните шаблон заявки и обоснуйте запрошенные разрешения. После устранения замечаний ревьюеров тестовую сборку можно запустить комментарием `bot, build`. [Подача заявки и ревью](https://docs.flathub.org/docs/for-app-authors/submission#submission-pr)

После одобрения Flathub создаст отдельный репозиторий приложения, соберёт пакет и опубликует его. Включите двухфакторную аутентификацию на GitHub и примите приглашение в репозиторий приложения в течение недели. Следующие стабильные версии подаются через PR в ветку `master` репозитория приложения. [Одобрение заявки](https://docs.flathub.org/docs/for-app-authors/submission#approval) · [Публикация обновлений](https://docs.flathub.org/docs/for-app-authors/maintenance#creating-updates)

Когда пакет появится во Flathub, его можно установить командой `flatpak install --user flathub "$APP_ID"`. Тестовую ветку при необходимости можно удалить отдельно командой `flatpak uninstall --user "$APP_ID//test"`.
