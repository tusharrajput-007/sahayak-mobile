# Report: SAHAYAK mobile app, night of 26 to 27-Dec-2026

All five pages, the sidebar and logout are built. They work against the internal site.
All automated tests pass on the final code, and the release build starts on the emulator.
Some actions that save were tested only with invented answers. They are listed below. Please try them once.

## Try it

- APK for a phone: `/home/user-code/tushar/sahayak-mobile/build/app/outputs/flutter-apk/sahayak-mobile.apk` (arm64, 22 MB).
- It installs next to the training app. The phone must reach the internal site.
- From the code: `fvm flutter run`. More in `README.md`.
- Another server needs only a build flag: `--dart-define=API_BASE_URL=https://.../api`.

## Commits

Commit messages are empty, as you asked. Oldest first:

| Commit | What |
|---|---|
| `a5ce424` | Foundation: project, theme, API, login session, sidebar, shared widgets |
| `77d76f4` | Login |
| `4b20953` | War Room |
| `0d38bea` | Meetings |
| `b974776` | Tasks |
| `956f636` | Masters |
| `234ed32` | Clean-up after the merge: code that two pages had written twice, safer emulator tests |

The commit after these adds this report.

## You must decide

1. **Map tiles.** The War Room and the team map load tiles from the public OpenStreetMap server, like the website. It has usage rules. Choose a tile server before a wide release. The build flag is `MAP_TILE_URL`.
2. **Signing.** The release APK is signed with the debug key. A store release needs its own key.
3. **AI suggestions fail on the internal site.** The one simulated meeting showed "The AI answer could not be read". A meeting from 2-Dec shows the same message. The cause is on the server. I did not change anything there.

## What is done, and what differs from the website

### Login
- Done: the same map image, zoom-out and slow drift behind the form. All checks and server errors, "Remember me", theme menu, credits.
- The website hides the map on phones. Here the form stands on a card in front of it, as the brief says.
- The title is a little smaller, so it fits on two lines.

### Sidebar and header
- Done: War Room, Meetings, Tasks, Masters, Log out, operation center switcher, theme menu, network status. Items follow the user's permissions.
- Added: a Log out row and the IST clock at the bottom of the sidebar.
- Left out, because they lead to pages outside this app: search, language, notification bell, assistant, profile, "Create operation center".

### War Room
- Done: name card, rename, close with one-time code, map with ripples and zoom-out, full page map, key numbers, district panel, attention list with reminders, help requests, live feed.
- Links to pages this app does not have open the website in the browser.
- Some map buttons are bigger than on the website, for fingers.

### Meetings
- Done: the meeting chooser, new and edit form with Google Meet and Zoom, people, cancel, live room with timer and transcript, note-taker, simulated meeting, minutes, suggestions, convert to task, share, export.
- Rows in the chooser use two lines, because one line does not fit on a phone.
- The website has no print or download of minutes, so the app has none.

### Tasks
- Done: board with drag and its animations, filters, task panel, all status moves, reassign, remind, comments, files, new task.
- On a phone the five columns stand below each other, as on the website.
- A deadline more than 30 days away shows the real reason under the field. The website shows only a general message.
- The public page for task owners is not in the app.

### Masters
- Done: all 11 tabs of the website, with search, filters, paging, export, add, edit, enable and disable. Also village import, the map for team bases, team members and IRS posts.
- Added: a Sort button, and the details that the website hides on phones.
- Changing the state also clears the district filter. The website keeps it and can show an empty list.
- The block form's example says "Demo Block". The website still says "Demo Circle".
- Roles is not a Masters tab on the website, so it is not here.

## What was tested

- Each page was compared with the website's source by a separate reviewer and tested on the Android emulator by a separate tester. This was repeated until no serious finding was left.
- 176 unit and widget tests pass. `flutter analyze` has no issues.
- Emulator tests pass on the final code: sidebar, Login, War Room, Meetings, Tasks and both Masters tests.
- The simulated meeting ran once, before the final clean-up. It was not repeated, because it uses paid AI.
- The release build was started on the emulator (x86_64 version). The arm64 APK for phones is from the same build, but was not run on a phone.
- Screen sizes: a normal phone, and 360 dp wide with 1.3x text. Light and dark.
- Screenshots of the app and the website: `/home/user-code/tushar/sahayak-mobile/screenshots/`, one folder per page. They are not in git, because the repo is public and they show real data.

### Tested only with invented answers, not on the real server

These would have messaged real people, changed existing data, or are not possible with the test login. **Try them once yourself.**

- **Tasks:** everything that saves. The server refuses the test login as a task owner, because it has no state.
- **War Room:** rename, close, reminders, "Start emergency call".
- **Meetings:** a real start, the note-taker, convert to task, adding a person, approving or rejecting an AI suggestion.
- **Masters:** village import, authenticator reset, "Customise" of the IRS list.

### Not tested at all

- iOS, a real phone, a tablet in landscape, a screen reader.
- Logins with fewer permissions on the real server. Unit tests cover some of them.

## Test records on the internal site

I checked the server's audit log after the last test: only `TEST-` records were changed. No task was created. The test messages went only to the test login.
Neither masters nor meetings can be deleted from the website, so these records stay. All masters are disabled.

- State `TEST- Mobile State` (ZZ), district `TEST- Mobile District`, block `TEST- Mobile Block`, village `TEST- Mobile Village`
- Department `TEST- Mobile Department`, designation `TEST- Mobile Designation`, disaster type `TEST- Mobile Disaster`, team type `TEST- Mobile Type`
- User `TEST- Mobile User`, response team `TEST- Mobile Team`, IRS post `TEST- Mobile Post`
- 1 finished meeting: `TEST- app live meeting`. It was the only simulated meeting, so AI was used only there.
- 13 cancelled meetings: `TEST- app meeting ...` and `TEST- tester meeting ...`

## Good to know

- From about 9:27 PM to 10:05 PM an early version used all live connections of the test login. Website tabs of that login may have updated more slowly. It is fixed, and a test covers it.
- Emulator tests that save data or use paid AI now run only with a flag. The table is in `README.md`.
- The emulator `sahayak_test` was made for this job.
