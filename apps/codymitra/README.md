# CodyMitra app

The CodyMitra Flutter app. Its layout follows Flutter's
[app architecture guide](https://docs.flutter.dev/app-architecture/case-study).

## Structure

```text
lib/
├── main.dart           App entry point
├── config/             Environment settings and dependency setup
├── routing/            Route names and router
├── utils/              Small helpers with no UI or business logic
├── data/
│   ├── models/         API request and response models
│   ├── services/       API clients and device storage
│   └── repositories/   Turn service data into domain models
├── domain/
│   ├── models/         Models used across the app
│   └── use_cases/      Logic that combines repositories (only when needed)
└── ui/
    ├── core/
    │   ├── themes/     Colors, text styles and theme
    │   └── widgets/    Widgets shared by several features
    └── <feature>/      One folder per feature
        ├── view_models/
        └── widgets/

test/                   Tests, mirroring lib/
testing/                Fakes and sample models shared by tests
```

## Rules

- Data flows one way: services → repositories → view models → widgets.
- Widgets never call services or repositories directly.
- Features do not import each other. Shared UI goes in `ui/core/`.
- File names use `snake_case`, such as `login_screen.dart` and `login_view_model.dart`.
- Delete a folder's `.gitkeep` once it has a real file.

## Commands

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```
