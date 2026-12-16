# quizlet

Mobile Programming Project

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Question source

Live quiz questions come from the [Open Trivia Database](https://opentdb.com/)
under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

## Running the tests

All tests (unit, widget and integration) run with one command and write
their results to `test_logs/`:

```bash
./scripts/run_all_tests.sh        # Linux / macOS
scripts\run_all_tests.cmd         # Windows command prompt
```

See [`scripts/README.md`](scripts/README.md) for the requirements and
options, and [`docs/test_cases.md`](docs/test_cases.md) for the list of
test cases. To run only part of them:

```bash
flutter test test                          # unit + widget tests, no device
flutter test integration_test -d <device>  # integration tests on a device
```
