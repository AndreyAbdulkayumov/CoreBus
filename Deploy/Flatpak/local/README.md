# Локальная установка приложения

## Подготовка Linux

Локальная сборка происходит только в Linux x64. 

Для загрузки всех зависимостей выполнить:

```bash
bash Deploy/Flatpak/local/setup-dependencies.sh
```

Повторить эту команду в случае обновления инструментов.

Дополнительные компоненты для заявки `prepare-flathub.sh` получит по её манифесту при сборке.

Подготовка исходников и списка NuGet описана в инструкции по публикации. [Публикация CoreBus во Flathub](../README.md)

## Локальная установка по манифесту

Скрипт для локальной установки `install-local.sh`. По умолчанию использует `Deploy/Flatpak/io.github.andreyabdulkayumov.CoreBus.yaml`.

Для начала нужно сгенерировать `nuget-sources.json`:

```bash
bash Deploy/Flatpak/local/generate-nuget-sources.sh
```

Скрипт сохраняет файл в `Deploy/Flatpak/nuget-sources.json`. При изменении версий nuget-пакетов прогнать скрипт заново!

После успешной генерации запустить команду установки из корня CoreBus. Команды запуска, проверки и удаления можно выполнить из любой папки.

| Действие | Команда |
| --- | --- |
| Установить или переустановить | `bash Deploy/Flatpak/local/install-local.sh` |
| Запустить | `flatpak run --user io.github.andreyabdulkayumov.CoreBus//test` |
| Проверить установку | `flatpak info --user io.github.andreyabdulkayumov.CoreBus//test` |
| Удалить | `flatpak uninstall --user io.github.andreyabdulkayumov.CoreBus//test` |

Если пакет установлен, `flatpak info` покажет сведения о сборке. Если пакета нет, команда сообщит об этом.

Сборка использует исходники, зависимости, метаданные и разрешения из манифеста. Скрипт выводит путь к результату в `Deploy/Artifacts/Flatpak/preflight.XXXXXXXX/repo`.

Повторный запуск переустанавливает ветку `test`. При запуске указывать `//test`. У веток с одинаковым App ID общие данные пользователя. 

Для работы с последовательным портом должно быть соответствующее разрешение.

Если его нет, то установить можно так:

```bash
sudo usermod -a -G dialout <имя пользователя>
```
