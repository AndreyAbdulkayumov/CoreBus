# Публикация приложения в Flathub

Если вдруг ты, мой дорогой автор, за истечением столь длительного промежутка времени забыл что такое flatpak и flathub, то я с радостью тебе напомню :)

Flatpak - это технология установки и запуска приложений на Linux. А Flathub - это магазин приложений в формате flatpak.

В текущей папке находятся несколько важных файлов:

`io.github.andreyabdulkayumov.CoreBus.yaml` - манифест сборки. flatpak-builder читает его, чтобы собрать приложение.

`io.github.andreyabdulkayumov.CoreBus.metainfo.xml` - описание, которое будет отображено на странице приложения в Flathub.

`io.github.andreyabdulkayumov.CoreBus.desktop` - файл с информацией о запуске и отображении приложения в системе.

`flathub.json` - настройка инфраструктуры сборки.

`generate-nuget-sources.sh` - скрипт для генерации файла `nuget-sources.json`. Он является удобной оберткой и использует стандартный flatpak-dotnet-generator.py, который рекомендует использовать официальная документация.

### 1. Обновление данных

* Обновить версию, дату и описание релиза в `io.github.andreyabdulkayumov.CoreBus.metainfo.xml`. Изменить описание при необходимости.

* Отправить изменения в удаленный репозиторий. Теперь это стабильный релиз. Его коммит используем далее.

* Обновить хэш коммита в манифесте `io.github.andreyabdulkayumov.CoreBus.yaml`. Flatpak Builder берёт исходники приложения из заданного коммита. Поэтому нужно указать хеш нового коммита в поле commit манифеста сборки.


### 2. Локальная проверка сборки

Посмотреть [инструкцию по локальной установке](./local/README.md). Установить локально, проверить и приступить к следующим шагам.

### 3. Подготовка ветки заявки

* На GitHub сделать форк [репозиторий Flathub](https://github.com/flathub/flathub), сняв флажок **Copy the master branch only**.

* На Linux с установленными Flatpak и Git открыть терминал в корне приложения и создать ветку от `new-pr`.

    ```bash
    git clone --branch new-pr "https://github.com/AndreyAbdulkayumov/flathub.git" "$PWD/../flathub-submission"
    git -C "$PWD/../flathub-submission" switch -c corebus-submission
    ```

* Поместить манифест, `flathub.json` и сгенерированный `nuget-sources.json` в корень форка (в папку flathub-submission). В заявку должны входить только файлы упаковки. Исходники, иконка и метаданные берутся из указанного коммита. Зависимости загружаются из NuGet.

### 4. Отправка заявки на ревью

Добавить манифест, `flathub.json` и сгенерированный `nuget-sources.json` в git. В сообщении коммита указать версию приложения. Затем отправить ветку в форк.

```bash
git -C "$PWD/../flathub-submission" add .
git -C "$PWD/../flathub-submission" commit -m "publish corebus version 3.5.4"
git -C "$PWD/../flathub-submission" push -u origin corebus-submission
```

Далее на GitHub открыть pull request из своей ветки `corebus-submission` в `flathub/flathub:new-pr`. Использовать такой заголовок `Add io.github.andreyabdulkayumov.CoreBus` и обосновать запрошенные разрешения. После прохождения ревью тестовую сборку можно запустить комментарием `bot, build`. [Подробнее про подачу заявки и ревью](https://docs.flathub.org/docs/for-app-authors/submission#submission-pr)

В процессе ревью возможно понадобится изменить манифест. 

Хэш коммита нужно менять только в этих случаях:
* изменения исходного кода
* изменение зависимостей
* обновление иконки, .desktop или .metainfo.xml 

После одобрения Flathub создаст отдельный репозиторий приложения, соберёт пакет и опубликует его. Далее нужно будет принять приглашение в репозиторий приложения в течение недели. 

Следующие стабильные версии подаются через PR в ветку `master` репозитория приложения. 

[Одобрение заявки](https://docs.flathub.org/docs/for-app-authors/submission#approval) 

[Публикация обновлений](https://docs.flathub.org/docs/for-app-authors/maintenance#creating-updates)

Когда пакет появится во Flathub, его можно установить командой `flatpak install --user flathub "io.github.andreyabdulkayumov.CoreBus"`. 

Тестовую ветку при необходимости можно удалить отдельно командой `flatpak uninstall --user "io.github.andreyabdulkayumov.CoreBus//test"`.
