# Локальная проверка CoreBus

## Подготовка Linux

Перед локальной сборкой или проверкой заявки запустите из корня CoreBus [скрипт подготовки](setup-dependencies.sh) от своего пользователя.

```bash
bash Deploy/Flatpak/local/setup-dependencies.sh
```

На системах с APT или DNF скрипт устанавливает или обновляет Flatpak, Git, средства загрузки и системные библиотеки .NET. Для этого он вызывает `sudo`. На других дистрибутивах заранее установите `flatpak`, `git`, `curl`, `tar`, `gzip`, Python 3.10 или новее и системные библиотеки .NET 10 через свой пакетный менеджер. [Подготовка Flatpak по дистрибутивам](https://flathub.org/en/setup) · [Системные библиотеки .NET](https://learn.microsoft.com/en-us/dotnet/core/install/linux-scripted-manual#dependencies)

Скрипт скачивает или обновляет .NET 10 SDK в `${XDG_DATA_HOME:-$HOME/.local/share}/corebus/dotnet`. При подготовке заполняется кэш NuGet для архитектуры машины по версиям проекта. Скрипт также устанавливает или обновляет пользовательские компоненты Flathub, в том числе `org.flatpak.Builder`, Freedesktop Platform и SDK 26.08, расширение SDK для .NET 10. [Установка .NET SDK](https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-install-script) · [Расширение SDK для .NET 10](https://github.com/flathub/org.freedesktop.Sdk.Extension.dotnet10)

Повторите эту команду, когда понадобится обновить инструменты. Дополнительные компоненты для заявки `prepare-flathub.sh` получит по её манифесту при сборке.

Подготовка исходников и списка NuGet описана в инструкции по публикации. [Публикация CoreBus во Flathub](../README.md)

## Локальная установка по манифесту

Понадобятся Linux с графическим сеансом, Flatpak и готовый манифест с зафиксированными исходниками и списком NuGet. Скрипт по умолчанию использует `Deploy/Flatpak/io.github.andreyabdulkayumov.CoreBus.yaml`. Дополнительный аргумент позволяет передать другой манифест с тем же форматом имени файла, который требуется во Flathub.

Если рядом с манифестом CoreBus ещё нет `nuget-sources.json`, сгенерируйте его из корня проекта. Повторите генерацию при изменении зависимостей NuGet. Для генерации требуется Python 3.10 или новее.

```bash
bash Deploy/Flatpak/local/generate-nuget-sources.sh
```

Скрипт сохраняет файл в `Deploy/Flatpak/nuget-sources.json`. После успешной генерации запустите команду установки из корня CoreBus. Команды запуска, проверки и удаления можно выполнить из любой папки.

| Действие | Команда |
| --- | --- |
| Установить или переустановить | `bash Deploy/Flatpak/local/install-local.sh` |
| Запустить | `flatpak run --user io.github.andreyabdulkayumov.CoreBus//test` |
| Проверить установку | `flatpak info --user io.github.andreyabdulkayumov.CoreBus//test` |
| Удалить | `flatpak uninstall --user io.github.andreyabdulkayumov.CoreBus//test` |

Если пакет установлен, `flatpak info` покажет сведения о сборке. Если пакета нет, команда сообщит об этом.

Сборка использует исходники, зависимости, метаданные и разрешения из манифеста. Скрипт выводит путь к результату в `Deploy/Artifacts/Flatpak/preflight.XXXXXXXX/repo`. Повторный запуск переустанавливает ветку `test`. При запуске указывайте `//test`. У веток с одинаковым App ID общие данные пользователя, поэтому для проверки на чистых настройках используйте отдельную учётную запись Linux.

Чтобы установить сборку на другой Linux-машине той же архитектуры, перенесите весь каталог `repo` и выполните:

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user "/путь/к/repo" io.github.andreyabdulkayumov.CoreBus//test
flatpak run --user io.github.andreyabdulkayumov.CoreBus//test
```

Для проверки последовательного порта у пользователя Linux должны быть права на соответствующий `/dev/tty*`.
