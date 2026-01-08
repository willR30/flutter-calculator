# flutter_calculator

Simple Flutter calculator with improved buttons and speech support.

## Summary

This app is a lightweight calculator built with Flutter. Key improvements made:
- Reusable, responsive `CalcButton` widget with consistent styling.
- Full calculator operations: add, subtract, multiply, divide, percent, toggle sign, clear, equals.
- Display of the current operation and result above the keypad.
- Text-to-speech (TTS) to speak results and speech-to-text (STT) to enter operations by voice.

See the main UI and logic in [lib/home-screen.dart](lib/home-screen.dart).

## Features

- Tap buttons to enter numbers and operations.
- Speak an operation (e.g. "7 plus 3") using the mic icon — the app will parse, compute, display, and speak the result.
- Press the speaker icon to hear the current operation and result.

## Quick setup & run

1. Install dependencies:

```bash
flutter pub get
```

2. Run on a real device (recommended for STT/TTS):

```bash
flutter run
```

Notes:
- Speech features require a device with a working microphone and appropriate permissions.
- If speech-to-text does not initialize, check `flutter run` logs for errors and ensure microphone permission is granted.

## Dependencies

- `flutter_tts` — text-to-speech
- `speech_to_text` — speech-to-text

These are declared in [pubspec.yaml](pubspec.yaml).

## Voice usage examples

- "7 plus 3" → 10
- "12 divided by 4" → 3
- "ten point five times two" → 21

If parsing fails, try speaking digits and operators clearly.

## Platform notes

- Android: ensure `RECORD_AUDIO` permission is granted. You may need to add or confirm the permission in `android/app/src/main/AndroidManifest.xml`.
- iOS: configure microphone usage description in `Info.plist` if testing on device.

## Next steps / improvements

- Improve speech parser to handle word-numbers more robustly and more natural phrases.
- Add accessibility labels and more polished animations for buttons.
- Add unit tests for calculation logic.

## Contact

If you want more features or a refactor (keyboard support, themeing, tests), tell me which one to implement next.
# flutter_calculator

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
