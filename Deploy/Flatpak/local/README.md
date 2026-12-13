# Локальная установка приложения

## Подготовка Linux

Локальная сборка происходит только в Linux x64. 

Для загрузки всех зависимостей выполнить:

```bash
bash Deploy/Flatpak/local/setup-dependencies.sh
```

Повторить эту команду в случае обновления инструментов.

## Локальная установка по манифесту

1. Проверить хэш коммита в манифесте сборки.

1. Сгенерировать `nuget-sources.json`:

    ```bash
    bash Deploy/Flatpak/generate-nuget-sources.sh
    ```

    Скрипт сохраняет файл в `Deploy/Flatpak/nuget-sources.json`. При изменении версий nuget-пакетов прогнать скрипт заново!

1. Запустить скрипт установки. Он использует [основной манифест](../io.github.andreyabdulkayumov.CoreBus.yaml).

Команды запуска, проверки и удаления можно выполнить из любой папки.

| Действие | Команда |
| --- | --- |
| Установить или переустановить | `bash Deploy/Flatpak/local/install-local.sh` |
| Запустить | `flatpak run --user io.github.andreyabdulkayumov.CoreBus//test` |
| Проверить установку | `flatpak info --user io.github.andreyabdulkayumov.CoreBus//test` |
| Удалить | `flatpak uninstall --user io.github.andreyabdulkayumov.CoreBus//test` |

Если пакет установлен, `flatpak info` покажет сведения о сборке. Если пакета нет, то команда сообщит об этом.

Скрипт выводит путь к результату в `Deploy/Artifacts/Flatpak/preflight.XXXXXXXX/repo`.

Повторный запуск переустанавливает ветку `test`. При запуске указывать `//test`. У веток с одинаковым App ID общие данные пользователя. 

Для работы с последовательным портом должно быть соответствующее разрешение.

Если его нет, то установить можно так (Ubuntu):

```bash
sudo usermod -a -G dialout <имя пользователя>
```
