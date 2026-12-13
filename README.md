# AfterGlow

**Планировщик фотопрогулок на закате для Android.** Выберите вечер в Бишкеке, Оше или Караколе, сравните облачность и вероятность дождя и запланируйте выезд. После первой загрузки прогноз и сохранённые планы доступны без сети.

**Авторы** — Daniel Volgin и Temirlan Ormushov · Android Development · Flutter и Dart 3

[Экраны](#screens) · [Запуск](#run) · [Архитектура](#architecture) · [Требования курса](#requirements) · [Extra Credit](#extra) · [Проверки](#checks) · [Демонстрация](#demo)

<a id="screens"></a>
## Экраны

| Прогноз | Карточка вечера | Мой выезд |
| :---: | :---: | :---: |
| <img src="docs/screenshots/forecast-light.png" alt="Прогноз, светлая тема" width="240"> | <img src="docs/screenshots/evening-light.png" alt="Карточка вечера, светлая тема" width="240"> | <img src="docs/screenshots/trip-light.png" alt="Мой выезд, светлая тема" width="240"> |
| <img src="docs/screenshots/forecast-dark.png" alt="Прогноз, тёмная тема" width="240"> | <img src="docs/screenshots/evening-dark.png" alt="Карточка вечера, тёмная тема" width="240"> | <img src="docs/screenshots/trip-dark.png" alt="Мой выезд, тёмная тема" width="240"> |

<details>
<summary>Форма выезда, список и настройки в обеих темах</summary>

| Новый выезд | Мои выезды | Настройки |
| :---: | :---: | :---: |
| <img src="docs/screenshots/form-light.png" alt="Новый выезд, светлая тема" width="240"> | <img src="docs/screenshots/trips-light.png" alt="Мои выезды, светлая тема" width="240"> | <img src="docs/screenshots/settings-light.png" alt="Настройки, светлая тема" width="240"> |
| <img src="docs/screenshots/form-dark.png" alt="Новый выезд, тёмная тема" width="240"> | <img src="docs/screenshots/trips-dark.png" alt="Мои выезды, тёмная тема" width="240"> | <img src="docs/screenshots/settings-dark.png" alt="Настройки, тёмная тема" width="240"> |

</details>

<a id="run"></a>
## Запуск на Android

Проект собирался с Flutter 3.47.9, Dart 3.13.7 и JDK 21 из Android Studio. В SDK Manager установите **Android SDK Platform 37.0** (`platforms;android-37.0`). Для запуска нужен эмулятор или Android-устройство с включённой отладкой.

1. Клонируйте проект и установите зависимости из корня репозитория.

   ```sh
   git clone https://github.com/temirlan1117/AfterGlow-.git
   cd AfterGlow-
   flutter doctor
   flutter pub get
   flutter devices
   ```

2. Получите ключ в [WeatherAPI](https://www.weatherapi.com/). Скопируйте [образец](config/env.example.json) в `config/env.local.json` и укажите свой ключ.

   ```json
   {
     "WEATHER_API_KEY": "ваш_ключ"
   }
   ```

3. Запустите приложение с локальной конфигурацией.

   ```sh
   flutter run --dart-define-from-file=config/env.local.json
   ```

В Android Studio тот же аргумент `--dart-define-from-file=config/env.local.json` укажите в **Run → Edit Configurations → main.dart → Additional run args**. После изменения ключа остановите приложение и запустите его заново. Без ключа доступны уже загруженный прогноз и выезды. Первая загрузка нового города требует ключа и сети.

Файл с ключом исключён из Git. Параметры `dart-define` входят в сборку, поэтому не публикуйте APK с личным ключом. Сгенерированные файлы `*.g.dart` уже включены в проект. После изменения DTO, интерфейса Retrofit или схемы drift обновите их командой `dart run build_runner build`.

<a id="architecture"></a>
## Архитектура

Мы выбрали **Flutter и Dart** как стек курса. Riverpod позволяет подменять часы, хранилища и внешние сервисы в тестах. Через потоки drift список и детали получают изменения из одной базы, поэтому оба экрана одинаково работают с сетью и без неё.

```mermaid
flowchart LR
    UI["Экраны Flutter"] -->|действия| State["Riverpod"]
    State -->|обновить прогноз| Repo["OfflineForecastRepository"]
    Repo -->|запрос| API["WeatherAPI"]
    API -->|ответ| Repo
    Repo -->|upsert| DB[("drift / SQLite")]
    State -->|сохранить выезд| Trips["TripsRepository"]
    Trips --> DB
    DB -->|watch через репозитории| State
    State -->|состояние| UI
```

| Каталог | Ответственность |
|---|---|
| [lib/features](lib/features/) | Прогноз, выезды, настройки и контроллеры экранов |
| [lib/core](lib/core/) | Маршруты, темы, общие виджеты и напоминания |
| [lib/data](lib/data/) | Модели, Retrofit, таблицы drift и репозитории |
| [lib/di](lib/di/) | Провайдеры Riverpod для внедрения зависимостей |
| [test](test/) и [integration_test](integration_test/) | Тесты логики, виджетов и сценария на устройстве |

### Как выбирается прогноз

[WeatherAPI Forecast API](https://www.weatherapi.com/docs/forecast-api/) возвращает время заката и почасовые данные. [Клиент Retrofit](lib/data/remote/weather_api.dart) вызывает `GET /v1/forecast.json` с координатами города в `q`, `days=3`, `lang=ru` и ключом. [Репозиторий](lib/data/repositories/forecast_repository.dart) разбирает время заката в часовом поясе города и выбирает ближайший час. Для заката в 17:27 используются данные за 17:00, для 17:40 — за 18:00. При равном расстоянии берётся более ранний час. Нажмите **ⓘ** в карточке, чтобы увидеть выбранное время.

Прошедшие закаты скрываются. При первом открытии города без кеша приложение запрашивает прогноз. Если данные уже есть, они сразу отображаются из базы. Для обновления потяните список вниз или нажмите кнопку обновления. При возврате из фона приложение проверяет, не прошло ли 30 минут с последней загрузки.

### Что сохраняется

| Хранилище | Данные |
|---|---|
| `forecast_evenings` | Город и местная дата образуют ключ. Строка содержит закат, выбранный час, погоду, значок и время обновления. |
| `photo_trips` | У каждого выезда собственный ID, город, место, время отправления, запланированный закат, заметка и необязательное напоминание. Обновление прогноза не меняет планы. |
| SharedPreferences | Тема, последний выбранный город и общий переключатель напоминаний. |

Моменты времени хранятся в UTC. На экране используется часовой пояс города. Форма предлагает выезд за 30 минут до заката. Для нового плана укажите место и выберите будущее время до заката. У прошедшего выезда можно исправить место и заметку, сохранив прежнее время.

### Напоминания

Можно выбрать 5, 15 или 30 минут до выезда. На Android 13 и новее приложение запрашивает разрешение при включении напоминания. При отказе план сохраняется без него. WorkManager создаёт разовую задачу с именем `afterglow.trip.<id>`. При переносе планировщик заменяет задачу, при отмене удаляет её и убирает показанное уведомление.

Перед показом уведомления фоновая задача повторно читает выезд и сверяет время, глобальную настройку и разрешение Android. Если выезд уже состоялся, уведомление не отправляется. Android может задержать фоновую задачу. В разделе **Настройки** можно приостановить все напоминания, включить их снова или повторить синхронизацию.

<a id="requirements"></a>
## 13 требований курса

| № | Требование | Что показать | Реализация |
|---|---|---|---|
| 1 | Экраны | Список прогнозов, карточка вечера, создание и редактирование выезда, список и детали планов, настройки | [Маршруты](lib/core/router/app_router.dart) · [Форма](lib/features/trips/trip_form_screen.dart) |
| 2 | Ленивые списки | Два `ListView.builder` получают данные из drift | [Прогноз](lib/features/forecast/forecast_screen.dart) · [Выезды](lib/features/trips/trips_screen.dart) |
| 3 | Темы | Две палитры Material 3 на основе `ColorScheme.fromSeed`, выбор сохраняется | [Палитры](lib/core/theme/app_theme.dart) · [Выбор темы](lib/features/settings/theme_controller.dart) |
| 4 | Анимация | Плавное появление погодных показателей и раскрытие пояснения по нажатию на ⓘ | [Карточка вечера](lib/features/forecast/evening_screen.dart) |
| 5 | Доступность | Голосовые подписи, управление с клавиатуры, крупный текст и уменьшенное движение | [Карточка](lib/core/widgets/action_card.dart) · [Анимации](lib/core/widgets/accessible_motion.dart) · [Проверки](test/accessibility_test.dart) |
| 6 | Жизненный цикл | Восстановление полей и маршрута, проверка прогноза при возврате | [Жизненный цикл](lib/app.dart) · [Форма](lib/features/trips/trip_form_screen.dart) |
| 7 | Состояние | Riverpod Notifier и AsyncNotifier хранят состояние и обрабатывают действия | [Прогноз](lib/features/forecast/forecast_controller.dart) · [Выезд](lib/features/trips/trip_form_controller.dart) |
| 8 | Навигация | Три вкладки с отдельными стеками, переход по городу и дате или ID, возврат назад | [go_router](lib/core/router/app_router.dart) |
| 9 | Асинхронный UI | Загрузка, данные, пустой список, ошибка и повтор запроса | [Статус прогноза](lib/features/forecast/forecast_widgets.dart) · [Выезды](lib/features/trips/trips_screen.dart) |
| 10 | Сеть и картинки | Dio, Retrofit, типизированный JSON, кеш значков и заглушки | [API](lib/data/remote/weather_api.dart) · [DTO](lib/data/remote/forecast_dto.dart) · [Значки](lib/features/forecast/forecast_widgets.dart) |
| 11 | Репозитории и DI | Провайдеры передают зависимости контроллерам и репозиториям | [Провайдеры](lib/di/forecast_providers.dart) · [Репозиторий](lib/data/repositories/offline_forecast_repository.dart) |
| 12 | Хранение | Две таблицы drift, реактивные запросы, кеш и локальные настройки | [Схема](lib/data/local/app_database.dart) · [Выезды](lib/data/repositories/trips_repository.dart) · [Настройки](lib/data/repositories/settings_repository.dart) |
| 13 | Фоновые задачи | WorkManager, уведомления, разрешение Android 13+, перенос и отмена | [Android](lib/core/notifications/android_trip_reminders.dart) · [Координатор](lib/core/notifications/trip_reminder_coordinator.dart) · [Манифест](android/app/src/main/AndroidManifest.xml) |

<a id="extra"></a>
## Extra Credit

Две функции из списка дополнительных заданий реализованы в рамках парного проекта.

**1. Offline-first синхронизация.** [Контроллер](lib/features/forecast/forecast_controller.dart) подписан на изменения базы через `watchCity`. При обновлении [репозиторий](lib/data/repositories/offline_forecast_repository.dart) запрашивает данные и передаёт их в [replaceCity](lib/data/repositories/local_forecast_repository.dart). В одной транзакции drift выполняет `upsert` по паре «город + дата» и удаляет устаревшие даты только у этого города. При `upsert` новая строка добавляется, а существующая обновляется. При сбое запроса прежний прогноз остаётся на экране. [Тесты кеша](test/offline_forecast_test.dart) проверяют повторное открытие и ошибки обновления.

**2. Интеграционный сценарий через пять экранов.** [Тест на Android](integration_test/forecast_trip_test.dart) открывает прогноз, выбирает вечер, проверяет показатели и раскрывает час прогноза. Затем заполняет форму, сохраняет «Ала-Арча», переходит в «Мои выезды» и открывает детали. В конце проверяет город, место и время выезда в SQLite. В тесте используются фиксированные часы, подставной ответ API и отдельная база в памяти. Ключ WeatherAPI не нужен.

<a id="checks"></a>
## Проверки

Из корня проекта выполните команды по отдельности.

| Команда | Что проверяет |
|---|---|
| `flutter analyze` | Статический анализ с правилами Flutter Lints |
| `flutter test` | Полный набор unit- и widget-тестов из `test/` |
| `flutter test --tags unit` | Только тесты логики и репозиториев |
| `flutter test integration_test/forecast_trip_test.dart` | Сценарий на подключённом Android-устройстве или эмуляторе |

Для последней команды запустите эмулятор. Открывать приложение заранее не требуется. Если устройств несколько, добавьте `-d <id>` из вывода `flutter devices`. Для демонстрации после теста снова запустите обычную сборку с ключом.

| Сценарий | Где проверить |
|---|---|
| Ближайший час, часовой пояс и разбор ответа WeatherAPI | [forecast_repository_test.dart](test/forecast_repository_test.dart) |
| Время выезда, валидация формы и редактирование | [trip_form_test.dart](test/trip_form_test.dart) · [trip_editing_test.dart](test/trip_editing_test.dart) |
| Выбор города после перезапуска, ошибка сети и повтор | [forecast_widget_test.dart](test/forecast_widget_test.dart) |
| Появление плана в списке, изменение и подтверждение отмены | [trip_form_widget_test.dart](test/trip_form_widget_test.dart) |
| Восстановление черновика и возврат из фона | [form_restoration_test.dart](test/form_restoration_test.dart) · [forecast_lifecycle_test.dart](test/forecast_lifecycle_test.dart) |
| Перенос, отмена и защита от устаревших уведомлений | [reminder_coordination_test.dart](test/reminder_coordination_test.dart) · [trip_reminders_test.dart](test/trip_reminders_test.dart) |

### Проверка на Android

На Android-эмуляторе загрузили прогноз Бишкека через WeatherAPI и сохранили выезд **Ala-Archa** с заметкой. Затем включили авиарежим, отключили Wi-Fi и перезапустили приложение. На экране остались две карточки вечеров и появилась надпись «Нет сети». В **Моих выездах** открылись сохранённый план и заметка. После проверки подключение восстановили.

Интеграционный тест прошёл на эмуляторе. Он проверяет путь от прогноза до записи выезда в базу. Для проверки доставки системного уведомления нужен отдельный запуск с разрешёнными уведомлениями.

<a id="demo"></a>
## Сценарий демонстрации

1. В **Прогнозе** выберите Бишкек и потяните список вниз. Откройте один из будущих вечеров. Нажмите **ⓘ**, чтобы сравнить время заката и час, за который показаны погодные данные.
2. Нажмите **Запланировать выезд**. Попробуйте сохранить форму без места, затем укажите место и заметку. Сохраните план и откройте его в **Моих выездах**.
3. Включите авиарежим, отключите Wi-Fi и заново откройте приложение. Проверьте, что прогноз и выезд сохранились. Измените заметку без сети. Включите сеть и обновите прогноз.
4. В **Настройках** смените тему. Перейдите между вкладками и вернитесь к деталям выезда.
5. Для проверки уведомлений включите напоминание у будущего выезда и разрешите уведомления Android. Перенесите выезд и убедитесь, что уведомление относится к новому времени. Для проверки отмены создайте второй план с напоминанием и отмените его до назначенного времени.
