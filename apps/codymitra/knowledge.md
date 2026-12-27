# CodyMitra app knowledge

## What this is
A Flutter app named CodyMitra. It uses the directory layout of Flutter's
[app architecture guide](https://docs.flutter.dev/app-architecture/case-study).
The app has a splash screen that fades to a demo counter home page.
Most feature folders exist only as `.gitkeep` placeholders.

## Where the code lives
- `lib/main.dart`: entry point (`MyApp`) and the demo `MyHomePage`.
- `lib/ui/splash/widgets/splash_screen.dart`: welcome animation, then opens `next`.
- `lib/config/`, `lib/routing/`, `lib/utils/`: planned setup and helpers.
- `lib/data/`: `models/`, `services/`, `repositories/`.
- `lib/domain/`: `models/`, `use_cases/`.
- `lib/ui/core/`: shared `themes/` and `widgets/`.
- `lib/ui/<feature>/`: one folder per feature, with `view_models/` and `widgets/`.
- `test/`: tests that mirror `lib/`.
- `testing/`: fakes and sample models shared by tests.

## Commands
- Install: `flutter pub get`
- Run: `flutter run`
- Analyze: `flutter analyze`
- Test: `flutter test`

## Conventions
- Data flows one way: services → repositories → view models → widgets.
- Widgets never call services or repositories directly.
- Features do not import each other. Put shared UI in `ui/core/`.
- File names use `snake_case`, for example `login_screen.dart`.
- Delete a folder's `.gitkeep` when the folder gets a real file.
- Lint rules come from `package:flutter_lints/flutter.yaml` in `analysis_options.yaml`.
- Keep tests in `test/` paths that mirror `lib/`.

## Gotchas
- `pubspec.yaml` sets `publish_to: 'none'`.
- Dart SDK constraint is `^3.10.7`; the code uses newer syntax such as
  `.fromSeed(...)` and wildcard parameters `(_, _, _)`.
- `SplashScreen` uses a 3 second timer. Widget tests must pump 3 seconds
  (or pass a shorter `duration`) before `pumpAndSettle` works.
- `SplashScreen` honors `MediaQuery.disableAnimationsOf(context)` for reduced motion.
- The home page is still the default Flutter counter demo.
