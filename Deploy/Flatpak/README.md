# Публикация CoreBus во Flathub и локальная установка

Для публикации Flathub собирает CoreBus по манифесту из заявки на GitHub. Для быстрой проверки текущих исходников можно сразу воспользоваться [локальной установкой](#локальная-установка-из-исходников).

## Подготовка Linux

Перед локальной сборкой или проверкой заявки запустите из корня CoreBus [скрипт подготовки](setup-dependencies.sh) от своего пользователя.

```bash
bash Deploy/Flatpak/setup-dependencies.sh
```

На системах с APT или DNF скрипт устанавливает или обновляет Flatpak, Git, средства загрузки и системные библиотеки .NET. Для этого он вызывает `sudo`. На других дистрибутивах заранее установите `flatpak`, `git`, `curl`, `tar`, `gzip` и системные библиотеки .NET 10 через свой пакетный менеджер. [Подготовка Flatpak по дистрибутивам](https://flathub.org/en/setup) · [Системные библиотеки .NET](https://learn.microsoft.com/en-us/dotnet/core/install/linux-scripted-manual#dependencies)

Скрипт скачивает или обновляет .NET 10 SDK в `${XDG_DATA_HOME:-$HOME/.local/share}/corebus/dotnet`. Скрипт локальной установки автоматически находит этот SDK. При подготовке заполняется кэш NuGet для архитектуры машины по версиям проекта. Скрипт также устанавливает или обновляет пользовательские компоненты Flathub, в том числе `org.flatpak.Builder`, Freedesktop Platform и SDK 26.08, расширение SDK для .NET 10. [Установка .NET SDK](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-install-script) · [Расширение SDK для .NET 10](https://github.com/flathub/org.freedesktop.Sdk.Extension.dotnet10)

Повторите эту команду, когда понадобится обновить инструменты. Дополнительные компоненты для заявки `prepare-flathub.sh` получит по её манифесту при сборке.

## Первая публикация во Flathub

### 1. Подготовьте исходники и манифест

- Опубликуйте стабильный релиз CoreBus в его репозитории. Добавьте в исходники файл запуска `.desktop`, метаданные AppStream `.metainfo.xml`, иконку и сведения о лицензии. В MetaInfo укажите описание на английском, скриншоты и сведения о релизе. [Требования к метаданным](https://docs.flathub.org/docs/for-app-authors/requirements#required-metadata) · [Руководство по MetaInfo](https://docs.flathub.org/docs/for-app-authors/metainfo-guidelines)
- Выберите постоянный ID приложения. В командах ниже используется `io.github.andreyabdulkayumov.CoreBus` на основе адреса репозитория CoreBus. Если выберете другой ID, замените его в командах и метаданных. [Правила выбора ID](https://docs.flathub.org/docs/for-app-authors/requirements#application-id)
- Напишите манифест `<ID>.yaml`, `<ID>.yml` или `<ID>.json`. Укажите зафиксированный релиз исходников, актуальную среду выполнения из Flathub и источники зависимостей NuGet для офлайн-сборки `CoreBus.Desktop/CoreBus.Desktop.csproj`. Flathub обычно собирает пакеты для `x86_64` и `aarch64`. Если поддерживается только одна архитектура, укажите её в `flathub.json`. [Сборка из исходников](https://docs.flathub.org/docs/for-app-authors/requirements#building-from-source) · [Необходимые файлы](https://docs.flathub.org/docs/for-app-authors/requirements#required-files)

Файлы для установки уже находятся в исходниках CoreBus. При упаковке каждому соответствует путь внутри пакета.

| Исходник | Путь в пакете |
| --- | --- |
| [io.github.andreyabdulkayumov.CoreBus.desktop](io.github.andreyabdulkayumov.CoreBus.desktop) | `/app/share/applications/io.github.andreyabdulkayumov.CoreBus.desktop` |
| [io.github.andreyabdulkayumov.CoreBus.metainfo.xml](io.github.andreyabdulkayumov.CoreBus.metainfo.xml) | `/app/share/metainfo/io.github.andreyabdulkayumov.CoreBus.metainfo.xml` |
| [MainLogo.png](MainLogo.png) | `/app/share/icons/hicolor/256x256/apps/io.github.andreyabdulkayumov.CoreBus.png` |

Файл `.desktop` запускает `CoreBus`, поэтому исполняемый файл с этим именем должен быть доступен из `/app/bin`. При подготовке следующего релиза обновите версию и дату в MetaInfo. [Расположение файлов Flatpak](https://docs.flatpak.org/en/latest/conventions.html) · [Проверка MetaInfo](https://docs.flathub.org/docs/for-app-authors/metainfo-guidelines#validation)

Flathub требует писать манифест без помощи ИИ, вручную открывать PR и самостоятельно писать текст заявки, коммитов и ответов на ревью. Если в приложение или его упаковку входят материалы, созданные с помощью ИИ, укажите затронутые части и примерный объём. Этот README и скрипты для локальных проверок подготовлены с помощью ИИ. Файл .desktop подготовлен с помощью ИИ целиком. ИИ использован для подготовки части MetaInfo и разметки списка возможностей. Текст списка предоставил автор CoreBus. [Политика Flathub](https://docs.flathub.org/docs/for-app-authors/requirements#generative-ai-policy)

Для офлайн-сборки создайте список NuGet из тех же исходников, которые выбрали для заявки. После подготовки Linux запустите из корня CoreBus следующий скрипт. Понадобится Python 3.10 или новее.

```bash
bash Deploy/Flatpak/generate-nuget-sources.sh
```

Скрипт запускает Flatpak .NET Generator для .NET 10 и Freedesktop 26.08, проверяет список по результату восстановления пакетов и сохраняет `Deploy/Flatpak/nuget-sources.json`. При переносе манифеста в форк положите сгенерированный JSON рядом с ним. [Flatpak .NET Generator](https://github.com/flatpak/flatpak-builder-tools/tree/master/dotnet)

### 2. Подготовьте ветку заявки

На GitHub сделайте форк `flathub/flathub`, сняв флажок **Copy the master branch only**. На Linux с установленными Flatpak и Git откройте терминал в корне CoreBus. Подставьте свой логин GitHub, затем создайте ветку от `new-pr`.

```bash
GITHUB_USER='ваш-логин'
APP_ID='io.github.andreyabdulkayumov.CoreBus'
FLATHUB_DIR="$PWD/../flathub-submission"

git clone --branch new-pr "https://github.com/$GITHUB_USER/flathub.git" "$FLATHUB_DIR"
git -C "$FLATHUB_DIR" switch -c corebus-submission
```

Поместите манифест и необходимые файлы упаковки, включая список источников NuGet, в корень форка. В заявку входят только файлы упаковки. Исходники CoreBus, иконка и метаданные загружаются из опубликованного релиза. [Порядок подачи заявки](https://docs.flathub.org/docs/for-app-authors/submission#submission-pr)

### 3. Соберите и проверьте кандидат на публикацию

В том же терминале из корня CoreBus запустите скрипт с манифестом из форка. В примере используется расширение `.yaml`.

```bash
bash Deploy/Flatpak/prepare-flathub.sh "$FLATHUB_DIR/$APP_ID.yaml"
```

Скрипт установит `org.flatpak.Builder` при необходимости, проверит манифест линтером, соберёт пакет в песочнице и проверит получившийся репозиторий. Скопируйте путь, который скрипт напечатал после `Validated Flatpak repository`, и установите сборку из него.

```bash
BUILT_REPO='/абсолютный/путь/к/preflight.XXXXXXXX/repo'
flatpak install --user "$BUILT_REPO" "$APP_ID"
flatpak run --user "$APP_ID"
```

Проверьте запуск, сохранение настроек и соединения, для которых пакет запрашивает разрешения. [Сборка и проверка по инструкции Flathub](https://docs.flathub.org/docs/for-app-authors/submission#build-and-install)

### 4. Отправьте заявку на ревью

Добавьте манифест и через `git add` укажите имена остальных файлов упаковки. Проверьте, какие файлы подготовлены к коммиту.

```bash
git -C "$FLATHUB_DIR" add -- "$APP_ID.yaml"
git -C "$FLATHUB_DIR" diff --cached --name-only
```

Введите своё сообщение коммита в редакторе Git и отправьте ветку в форк.

```bash
git -C "$FLATHUB_DIR" commit
git -C "$FLATHUB_DIR" push -u origin corebus-submission
```

В интерфейсе GitHub откройте pull request из своей ветки `corebus-submission` в `flathub/flathub:new-pr`. Используйте формат заголовка `Add <ID приложения>`, сохраните шаблон заявки и обоснуйте запрошенные разрешения. После устранения замечаний ревьюеров тестовую сборку можно запустить комментарием `bot, build`. [Подача заявки и ревью](https://docs.flathub.org/docs/for-app-authors/submission#submission-pr)

После одобрения Flathub создаст отдельный репозиторий приложения, соберёт пакет и опубликует его. Включите двухфакторную аутентификацию на GitHub и примите приглашение в репозиторий приложения в течение недели. Следующие стабильные версии подаются через PR в ветку `master` репозитория приложения. [Одобрение заявки](https://docs.flathub.org/docs/for-app-authors/submission#approval) · [Публикация обновлений](https://docs.flathub.org/docs/for-app-authors/maintenance#creating-updates)

Когда пакет появится во Flathub, его можно установить командой `flatpak install --user flathub "$APP_ID"`. Если на той же машине ещё установлен кандидат из локального репозитория с этим ID, сначала удалите его командой `flatpak uninstall --user "$APP_ID"`.

## Локальная установка из исходников

Понадобятся Linux с X11 или XWayland, Flatpak и .NET 10 SDK. Скрипт поддерживает `x86_64` и `aarch64`. Для загрузки зависимостей нужен доступ к NuGet и Flathub.

Из корня CoreBus выполните:

```bash
bash Deploy/Flatpak/install-local.sh
flatpak run --user io.github.andreyabdulkayumov.CoreBusLocal//local
```

Скрипт собирает текущие исходники, устанавливает пакет для текущего пользователя и сохраняет `CoreBus-local-<архитектура>.flatpak` в `Deploy/Artifacts/Flatpak/`. Повторный запуск переустановит локальную сборку. Настройки, макросы и журналы находятся в `~/.var/app/io.github.andreyabdulkayumov.CoreBusLocal/data/CoreBus/`.

Для установки уже собранного файла на другой Linux-машине той же архитектуры потребуется только Flatpak. Выполните в каталоге с файлом пакета:

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user --bundle "./CoreBus-local-$(flatpak --default-arch).flatpak"
flatpak run --user io.github.andreyabdulkayumov.CoreBusLocal//local
```

Для проверки последовательного порта предоставьте доступ к устройствам на время запуска. У пользователя Linux также должны быть права на нужный `/dev/tty*`.

```bash
flatpak run --user --device=all io.github.andreyabdulkayumov.CoreBusLocal//local
```

Чтобы удалить локальный пакет, выполните `flatpak uninstall --user io.github.andreyabdulkayumov.CoreBusLocal//local`.
