# SAHAYAK mobile app

The phone app of SAHAYAK, the Emergency Operations Console. It looks and works like the website:
login, War Room, Meetings, Tasks and Masters, on the same API.

## Set up

Flutter 3.50.0 is pinned in `.fvmrc`. With [fvm](https://fvm.app) installed:

```
fvm install
fvm flutter pub get
```

## Run

```
fvm flutter run
```

The app talks to the internal test site. Another server needs only a build flag:

```
fvm flutter run --dart-define=API_BASE_URL=https://example.com/api
fvm flutter build apk --release --split-per-abi --dart-define=API_BASE_URL=https://example.com/api
```

## Structure

| Folder | What |
|---|---|
| `lib/main.dart` | Start of the app, providers, theme |
| `lib/router.dart` | Login guard, permission check, the shell around the pages |
| `lib/navigation.dart` | Pages of the menu and tabs of Masters: title, icon, path, permission |
| `lib/constants.dart` | API address, intervals, texts used everywhere |
| `lib/theme/` | Colours (light and dark), text sizes, radii, shadows, animation times |
| `lib/models/` | Data from the API |
| `lib/services/` | API client, session, live events, refreshing data, dropdown lists |
| `lib/components/` | Shared widgets; `forms/` for fields, `layout/` for header, menu and page frame |
| `lib/screens/<page>/` | One folder per page: its routes, screens, widgets and constants |
| `lib/utils/` | Dates in Indian time, times of day, links |

How it works:

- **Login.** The access token stays in memory. The refresh cookie is in the phone's secure storage
  (Keystore, Keychain), because it can log in for up to 30 days. A 401 refreshes once for all
  waiting calls.
- **Fresh data.** `LiveQuery` polls and also fetches again on live events. It stops while the app
  is in the background.
- **Forms.** `AppForm` holds the checks and errors; `AppField` shows them.

## Test

```
fvm flutter analyze
fvm flutter test
```

The tests in `integration_test/` run the real app on an emulator and save pictures in
`screenshots/` (not in git: they can show real data). They read the test login from a file inside
the app's own folder, and delete it. With the debug app installed once:

```
adb shell run-as com.velsof.sahayak_mobile sh -c "'mkdir -p files; cat > files/test-login'" < login.txt
fvm flutter drive --driver=test_driver/integration_test.dart --target=integration_test/shell_test.dart
```

Every test refuses to run unless `API_BASE_URL` is an internal test site. What they do there:

| Test | On the server | Needs |
|---|---|---|
| `shell`, `login`, `war_room`, `tasks` | log in and read; writes get invented answers | |
| `meetings` | the same; with the flag it makes two `TEST-` meetings and cancels them | `--dart-define=CREATE=true` |
| `masters`, then `masters_people` | make, change and disable `TEST-` records, which cannot be deleted | `--dart-define=CREATE=true` |
| `meeting_room` | plays one simulated meeting, which uses the **paid AI**, and emails its minutes to the test login | `--dart-define=PAID_AI=true` |

`login.txt` has the email on line 1 and the password on line 2. Keep it outside the project.

## Credits

Font: [Inter](https://rsms.me/inter/), SIL Open Font License (`assets/fonts/Inter-LICENSE.txt`).
Map: © OpenStreetMap contributors.
