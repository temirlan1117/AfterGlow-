# AfterGlow

Android-приложение для планирования фотопрогулок на закате.
Трек: Flutter и Dart — стек курса, с Riverpod для состояния и drift для данных.

## Текущий этап

Подготовлены Android-проект, стартовый экран, корневой ProviderScope,
зависимости и конфигурация. Прогноз, навигация, темы, база и напоминания
будут реализованы следующими этапами. Стартовый экран работает без API-ключа.

## Запуск

Используемый SDK: Flutter 3.47.9 / Dart 3.13.7. Нужны Android SDK,
совместимый JDK и Android-устройство или эмулятор (`flutter doctor`).
Android-сборка использует compileSdk 37; установите Android SDK Platform 37.

```sh
flutter pub get
flutter run
```

Для будущего подключения WeatherAPI скопируйте `config/env.example.json`
в `config/env.local.json` и укажите свой ключ `WEATHER_API_KEY`:

```sh
flutter run --dart-define-from-file=config/env.local.json
```

Локальная конфигурация исключена из Git. Не добавляйте ключи в исходники.
Параметры dart-define входят в сборку и не являются защищённым хранилищем.
Планируемый источник погоды: https://www.weatherapi.com/.

## Структура

```text
lib/
  main.dart              # Запуск и ProviderScope
  app.dart               # Корневой виджет
  core/
    config/              # Параметры сборки
    theme/               # Темы
    router/              # Навигация
    notifications/       # Разрешения и фоновые задачи
  data/
    remote/              # API и DTO
    local/               # drift и локальные настройки
    repositories/        # Доступ к источникам данных
  di/                    # Провайдеры зависимостей
  features/
    forecast/            # Прогноз и карточка вечера
    trips/               # Форма, список и детали выездов
    settings/            # Настройки
```

Экраны отображают состояние, Notifier управляет им, репозитории работают
с источниками данных. HTTP и SQL не должны находиться в UI.
Пустые каталоги сохранены через `.gitkeep` для следующих этапов.

## Проверки

```sh
flutter analyze
flutter test
```

Сейчас есть только стартовая проверка виджета. Предметные unit-, widget-
и интеграционные тесты, скриншоты и таблица требований появятся с реализацией функций.
