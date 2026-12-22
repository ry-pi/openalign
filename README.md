# OpenAlign

OpenAlign is a free, local iPhone tracker for clear-aligner wear time. It is an open-source (GPL-3.0) clone of [AlignTrack](https://align-track-zeta.vercel.app/): the same home timer, history, tray log, and settings, plus the same backup file so an AlignTrack export imports here and an OpenAlign export imports back.

Nothing leaves the phone. There is no account, no server, and no analytics.

| | |
| --- | --- |
| Version | 1.1 (5) |
| Bundle id | `com.local.openalign` |
| Widget | `com.local.openalign.widgets` |
| SideStore source | https://raw.githubusercontent.com/ry-pi/openalign/source/apps.json |
| Minimum iOS | 18 |

SideStore 0.7 rewrites those ids to `com.local.openalign.<TEAM>` and `com.local.openalign.<TEAM>.widgets`. This tree is set up for team `3RXRHWMP6P`.

## Install with SideStore

1. Install [SideStore](https://sidestore.io) 0.7 and sign in with the Apple ID you use for sideloading.
2. In SideStore, open Sources and add:

   `https://raw.githubusercontent.com/ry-pi/openalign/source/apps.json`

3. Install **OpenAlign**. The source points at the unsigned IPA attached to the GitHub release `v1.0-1`. SideStore signs it.
4. Open the app once and finish the setup card (current tray, start date, whether they are in, and how long they have been out today). That writes the first backup and lets the widget see the App Group.

Refresh the source when a newer build is published. Each release is `v<version>-<build>` and is inserted at the top of `apps.json`.

The IPA is also on the release page: https://github.com/ry-pi/openalign/releases/tag/v1.1-5

## Action Button

The toggle runs in the widget extension, so it updates wear state without opening OpenAlign. The app picks up the change the next time it is opened.

1. Install OpenAlign and open it once.
2. Open **Settings → Action Button → Controls**.
3. Choose **Toggle Aligners**.

The same actions are in Shortcuts: Toggle Aligners, Take Out Aligners, and Put In Aligners. They are marked not to open the app.

Home Screen and Lock Screen widgets show wearing or out, plus time worn today. If SideStore did not grant a shared App Group, the widget says so instead of showing an empty day.

## What the screens do

- **Home.** Date, a ring for today’s progress toward the wear goal, the current session (`HH:MM:SS`), worn today, goal remaining, out today, and out-budget left. The budget turns orange and reads “28mins over” once you pass it. **Take them out** / **Put them in** switches state.
- **History.** Seven-day average, Safe or Low Wear against the 20-hour line, a Mon–Sun bar chart with the goal line and the dashed minimum-safe line, and 14 compliance rows. A row opens that day’s sessions. Sessions can be added, edited, or deleted. Delete is undoable for a few seconds.
- **Tray.** Active tray, days left, dates, progress, a day-by-day tray calendar, previous trays, and **Add Next Tray**. Trays default to 7 days. The pencil edits number and dates. Tapping a calendar day shows that day's tray and wear time.
- **Settings.** Daily goal (22 hours recommended), wear reminder, 24-hour clock, English or Español, Light / Dark / OLED / System, OpenAlign or Modern interface, export, import, and reset. OpenAlign keeps the AlignTrack layout. Modern uses stock SwiftUI lists and compact headers. OLED is stored as Dark in AlignTrack backups. The 24-hour switch changes clock times such as session start and end. The reminder schedules a local notification after that many minutes out, and cancels it when the aligners go back in.
- **Debug.** Settings → Debug runs a report (storage path, which App Group resolved, shortcut and control registration, notification permission, counts, version) and copies it.

Backups are AlignTrack JSON (`.json` share sheet, file picker to import). Unknown keys are kept. An open wear session is stored without an `end` field.

## App Group

SideStore does not grant a custom group. The profile usually contains `group.com.SideStore.SideStore.<TEAM>` (for this team, `group.com.SideStore.SideStore.3RXRHWMP6P`). The app and the widget read groups from the embedded profile and the signed entitlements, try those containers first, and only then try `group.com.local.openalign` and `group.com.local.openalign.<TEAM>`. A group counts only after a file written there can be read back. Debug prints the chosen group and the widget’s heartbeat.

`ALTAppGroups` in both Info.plists is `group.com.local.openalign`, which is what SideStore reads when it builds the profile. The entitlements ask for the same key.

If no container accepts a file, the app still stores its backup in its own Application Support folder. The widget and the Action Button cannot see that copy. That is the main thing to check on a device: Debug should name one chosen group, and the widget heartbeat should name the same kind of group.

## Build

GitHub Actions workflow **Unsigned IPA** runs the unit tests on an iPhone simulator and builds `OpenAlign-unsigned.ipa` on macOS. The IPA is attached to a release tagged `v<version>-<build>`, and the SideStore source branch is updated from that asset.

On a Mac with Xcode 16 or newer:

```bash
python3 scripts/gen_xcodeproj.py
bash scripts/build-unsigned-ipa.sh
```

Linux cannot run `xcodebuild`. The round-trip tests live in `OpenAlignTests` and run in the workflow.

## License

[GPL-3.0](LICENSE). OpenAlign is not medical advice. Wear times are a personal log; follow the schedule from your dentist or orthodontist.
