# Australian Citizenship Test

Flutter app (Android and iOS) for practising the Australian citizenship test.

- 306 original questions written from "Australian Citizenship: Our Common Bond" (testable section, pages 7-43), each with an explanation and a book page reference.
- **Values Gate**: five values questions, one wrong answer ends the run. Mirrors the real rule that all five values questions must be right.
- **Mock test**: 20 questions, 45 minutes, graded with the real rules (15/20 and 5/5 values). The result screen explains why you passed or not.
- Learn cards per topic, spaced-repetition review, weak spots, glossary with Arabic help, test-day guide, read-aloud (en-AU).
- UI in English and Arabic (RTL). Questions stay in English, like the real test.

## Source and licence
Content is derived from "Australian Citizenship: Our Common Bond" (c) Commonwealth of Australia 2020, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). The Commonwealth Coat of Arms is not used. This app is not affiliated with or endorsed by the Australian Government or the Department of Home Affairs.

## Development
```
flutter pub get
flutter analyze
flutter test --exclude-tags screenshots
python3 tools/build_content.py   # rebuild assets/data from tools/content
```
Ads, in-app purchases and Firebase are configuration hooks only (`lib/core/config`). No live keys are stored in this repo.

CI (`.github/workflows/ci.yml`) runs analyze, tests and a release APK build on Linux. `android_release.yml` is manual only.
