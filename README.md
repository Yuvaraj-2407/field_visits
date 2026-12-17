# Field Visits: works without signal

An offline-first Flutter app for field agents who visit small shops all day.
Log a visit, see today's visits, and **trust that nothing is lost when the network drops**.

> Built for the ID8NXT *"Works without signal"* take-home.

![Field Visits logo](assets/branding/app_icon_rounded.png)

**Demo videos** (prod build on a real Android phone, about 90 seconds each):

- [Fresh install](docs/demo.mp4): log a visit, lose signal, log two more, restart the app, get signal back and watch them upload. Then theme, language, and a reminder that opens the form.
- [With past visits](docs/demo-with-history.mp4): the same steps on a phone that already has visits from earlier days (sample data).

---

## Run it

```bash
flutter run
```

That's it: `lib/main.dart` starts the **dev** flavor on whatever device is connected.
No code generation, no API keys, no backend to start. Requires **Flutter 3.44+**.

Pick a platform:

```bash
flutter run -d chrome      # web
flutter run -d macos       # macOS desktop (needs Xcode)
flutter run -d windows     # Windows desktop (on a Windows PC with Visual Studio)
flutter run                # iOS simulator / Android emulator / phone
```

> First time after cloning a fresh copy without platform folders: `bash tool/setup.sh`
> (runs `flutter create` for android, ios, macos, web and windows, and installs the VS Code launch configs).

```bash
flutter test        # unit, bloc, widget and real-Hive storage tests
flutter analyze     # static checks (strict casts, strict raw types)
```

### Branding (app icon + splash)

The logo (a map pin with a check mark: *a visit, logged*) is drawn in code (`core/widgets/app_logo.dart`) for the animated intro, and exported as PNGs in `assets/branding/`. The generated icons and launch screens are already committed. To regenerate them after changing the PNGs:

```bash
dart run flutter_launcher_icons          # app icon: Android (adaptive), iOS, web, macOS, Windows
dart run flutter_native_splash:create    # native launch screen, light + dark, Android 12+
```

On launch: native splash (same colours) → a 1.7 s animated intro (pin drops, check draws, name, tagline, 4 feature chips; tap to skip; honours *reduce motion*) → today's visits.

### Flavors

| Flavor | Command | Mock API fails | Banner |
|---|---|---|---|
| **dev** (default) | `flutter run` or `flutter run -t lib/main_dev.dart` | ~50% (to show the retry flow) | `DEV` ribbon |
| **prod** | `flutter run -t lib/main_prod.dart --release` | ~15% | none |

Each flavor is a `FlavorConfig` (`lib/core/config/flavor_config.dart`): app name, API base URL,
mock failure rate and latency.

### VS Code launch configs

`.vscode/launch.json` (source: `tool/vscode/launch.json`) has a config for every flavor × platform:
**DEV / PROD · pick device (iOS / Android)**, **DEV / PROD · Chrome**, **DEV / PROD · macOS**,
**DEV / PROD · Windows**, and **DEV · profile** for performance checks.

---

## Platforms & responsive layout

| Platform | Status | Notes |
|---|---|---|
| Android | ✅ tested on a phone | `INTERNET` + `ACCESS_NETWORK_STATE` in the manifest |
| iOS | set up, final version not re-tested | no extra permissions needed |
| Web (Chrome) | set up, final version not re-tested | Hive stores data in IndexedDB, so visits survive a page reload |
| macOS | set up, final version not re-tested | `network.client` entitlement added (Debug + Release) |
| Windows | set up, final version not re-tested | build on a Windows PC (Flutter can't cross-compile Windows from a Mac) |

The UI adapts to the window size with Material 3 size classes (`lib/core/responsive/responsive.dart`,
based on `MediaQuery.sizeOf`):

| Width | Layout |
|---|---|
| **< 600** phones | Single column, floating **Log visit** button, form opens as its own screen |
| **600–1023** tablets / small windows | Same flow, content centred at a readable max width |
| **≥ 1024** desktop, web, large tablets | **Two panes**: visit list on the left, form always open on the right. Click a card to edit it in place |

Logos, thumbnails and the progress ring scale with the screen too (`context.scaled`, also `MediaQuery`), and the home screen is tested at 320, 360, 430 and 800 pt wide.

Also: text scaling is respected (clamped to 0.9–1.4× so layouts never break), outcome tiles go from
2×2 to one row of 4 when there is room, and mouse/trackpad drag is enabled so pull-to-refresh and
swipe-to-delete work on desktop and web. Every card also has an **Edit / Delete** menu, so nothing
depends on swipe gestures.

---

## What it does

**The core**

- **Two screens.** *Today's visits* (newest first, with earlier days listed below) and *Log a visit* (shop name, outcome, note).
- **Saved on the phone.** Every visit is written to **Hive** *before* any upload is tried, so it survives no signal, app kills and restarts.
- **Visible sync status.** Each card shows `Pending` → `Syncing` → `Synced`, or `Retrying` with the reason and the number of tries.
- **Sync + retry.** Unsynced visits go to a mock API that fails at random. Failures retry automatically with exponential backoff (2s, 4s, 8s … 60s max).

**Beyond the core**

- **Past visits** grouped by day: Yesterday, then dates. A visit that hasn't uploaded never drops out of sight at midnight.
- **Full CRUD.** Create, read, tap a card to **edit** (it goes back to pending), swipe to **delete** with **Undo**.
- **Syncs right after you save** and the moment signal returns (connectivity_plus), on app start, on app resume, on pull-to-refresh, and from the sync button.
- **Offline banner** that slides in when the phone loses network.
- **Edit-during-upload safety.** If a visit is edited while its upload is in flight, the old result never overwrites the new edit. It goes back to pending and the latest version is synced.
- **Idempotent uploads.** The visit id travels with every upload, so a retried request can't create duplicates on a real server.
- **Polished UI.** Material 3, light and dark mode, animated summary card (counters and progress), staggered list entrance, animated status pills, outcome tiles and page transitions.
- **Shop-front photo** *(stretch goal)*: take one with the camera or pick from the gallery, preview / change / remove in the form, thumbnail on each card, tap for full-screen pinch-to-zoom.
Photos are saved as **real JPEG files on the device**, in the app's private folder (`<documents>/visit_photos/<visitId>.jpg`), the same way a camera app keeps them. Hive only stores `hasPhoto`.
They're resized to max 1600 px at 75% quality (~150–300 KB) so they upload well on weak networks. Files are written atomically (temp file, then rename).
Deleting a visit keeps its photo until the next launch so **Undo** brings it back, then orphan files are cleaned up. On web (no file system) photos go to IndexedDB instead.
- **Plain language.** Customers see *Waiting → Uploading → Uploaded*, never error codes or retry counts. Technical details stay in the logs.

**Settings screen** (gear icon). Every change applies instantly and is saved on the device.

- **Appearance:** System / Light / Dark theme and 5 accent colours. The whole app re-themes live.
- **Language:** English, தமிழ், हिन्दी, العربية (Arabic switches the layout to right-to-left). Dates, times and weekday names follow the language.
- **Reminders & notifications** (local, on-device: no server, no push keys):
  - **Daily reminder** at a time you pick, on the weekdays you pick.
  - **Remind me tomorrow:** a one-off reminder at your reminder time.
  - **Upload alerts:** a notification if visits still haven't uploaded after 2 hours (cancelled automatically once they do). The 2 hours count from when the visit was saved, so retries don't delay it.
  - **Tapping a notification goes to the right place:** reminders open the *Log a visit* form, upload alerts open the list. It never closes a form you are filling in.
  - **Send a test notification.**
  - **Permission** (via `permission_handler` on Android/iOS): asked once on first launch, and again whenever a reminder is turned on. If declined, the switch stays off; if declined permanently, the message has an **Open settings** button.
  - On web the browser can show notifications but can't schedule them, so the screen says so.
- **About:** app version and build, environment (dev builds only, customers never see it), and where your data lives.

---

## Architecture

Clean Architecture, feature-first, with a shared `core`:

```
lib/
├── main.dart / main_dev.dart / main_prod.dart   Flavor entry points
├── bootstrap.dart                               Init binding, DI, sync engine, runApp
├── app.dart                                     MaterialApp, theme, router, app-resume sync
│
├── core/                                        Shared, feature-agnostic
│   ├── config/flavor_config.dart                dev / prod settings
│   ├── constants/                               app_constants, app_strings, durations
│   ├── di/injection.dart                        get_it: the only place that knows concrete classes
│   ├── error/                                   exceptions (data) → failures (domain)
│   ├── l10n/                                    AppLocalizations + translations (en, ta, hi, ar)
│   ├── network/connectivity_service.dart        online / offline stream
│   ├── notifications/notification_service.dart  local notifications: show, schedule once / weekly
│   ├── responsive/responsive.dart               breakpoints, size classes, ResponsiveCenter
│   ├── routing/app_router.dart                  named routes + fade/slide transition
│   ├── sync/sync_scheduler.dart                 WHEN to sync: triggers + backoff
│   ├── theme/                                   colors, spacing, radius, light/dark theme
│   ├── usecase/usecase.dart                     UseCase<Output, Params> contract
│   ├── utils/                                   Result<T> (Ok / Err), date helpers
│   └── widgets/                                 Reusable UI: AppButton, AppTextField, AppCard,
│                                                StatusPill, EmptyStateView, FadeSlideIn,
│                                                SpinningIcon, AppScrollBehavior, snackbar helper
│
├── features/settings/                       Same three layers as visits
│   ├── domain/       AppSettings (theme, language, accent, reminders), SettingsRepository
│   ├── data/         Hive repository + tolerant JSON model (bad values fall back to defaults)
│   └── presentation/ SettingsCubit (app-wide), SettingsPage, pickers, section widgets
│
└── features/visits/
    ├── domain/                                  Pure Dart: no Flutter, no Hive
    │   ├── entities/        visit.dart (Visit, SyncStatus, VisitOutcome), visit_history.dart (grouped by day), sync_report.dart
    │   ├── repositories/    visit_repository.dart (contract)
    │   └── usecases/        WatchVisitHistory, AddVisit, UpdateVisit, DeleteVisit,
    │                        RestoreVisit, SyncPendingVisits
    ├── data/
    │   ├── models/          visit_model.dart (Hive map + API payload)
    │   ├── datasources/     visit_local_data_source.dart  (Hive CRUD + watch)
    │   │                    visit_remote_data_source.dart (mock API → assets/mock_api/*.json)
    │   └── repositories/    visit_repository_impl.dart    (offline-first logic)
    └── presentation/
        ├── bloc/            VisitsBloc: list, connectivity, sync, delete/undo
        ├── cubit/           VisitFormCubit: create / edit form
        ├── pages/           visits_page.dart, visit_form_page.dart
        └── widgets/         VisitForm (shared by page + side panel), VisitFormPanel,
                             VisitCard, SyncStatusBadge, SyncSummaryCard,
                             OutcomeSelector, OfflineBanner, enum → UI extensions
```

**Dependency rule:** `presentation → domain ← data`. The domain knows nothing about Flutter, Hive or HTTP.

### How a visit flows

```
 Log visit ─► VisitFormCubit ─► AddVisit ─► VisitRepository.addVisit
                                              └─► Hive (status: pending)  ✅ safe on the phone
                                                     │
                                        Hive.watch() ─► VisitsBloc ─► list updates instantly

 SyncScheduler (visit saved · start · network back · resume · pull-to-refresh · backoff timer)
   └─► SyncPendingVisits ─► repository.syncPendingVisits()
         for each unsynced visit:
           mark syncing ─► remote.uploadVisit()
             ok   → synced          (unless edited meanwhile → pending)
             fail → failed + error  → scheduler retries in 2s, 4s, 8s … 60s
```

### Key decisions

| Decision                                    | Why                                                                                                |
| ------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| **Local-first writes**                      | The UI never waits on the network; Hive is the source of truth.                                    |
| **Hive with plain maps** (no adapters)      | No `build_runner`, so the project really runs with one command.                                    |
| **Scheduler separate from the repository**  | The repository knows *how* to sync and the scheduler knows *when*. Each is testable on its own.    |
| **Mock API reads** `assets/mock_api/*.json` | Responses look like a real backend; swap in an HTTP data source without touching the domain or UI. |
| `Result<T>` **instead of throwing**         | Data-layer exceptions become typed `Failure`s at the repository boundary.                          |
| **BLoC for the list, Cubit for the form**   | The list reacts to streams (visits, connectivity); the form is simple state.                       |

---

## Permissions

| Platform | Permission | Why |
|---|---|---|
| Android | `INTERNET` | Upload visits (release builds have no network without it). |
| Android | `ACCESS_NETWORK_STATE` | Detect when signal returns so sync starts immediately. |
| Android | `POST_NOTIFICATIONS` | Android 13+ notification permission (asked when a reminder is turned on). |
| Android | `RECEIVE_BOOT_COMPLETED` | Re-arm scheduled reminders after the phone restarts. |
| iOS / macOS | Notification prompt | Asked once on first launch and when a reminder is turned on. |
| Android | `CAMERA` | Shop-front photo. Asked at runtime with **permission_handler** right before the camera opens; "don't ask again" leads to an **Open settings** button. |
| iOS | `NSCameraUsageDescription` | Same camera flow via **permission_handler**. |
| iOS | `NSPhotoLibraryUsageDescription` | Shown only on older iOS; iOS 14+ uses the system photo picker. |
| macOS | `com.apple.security.files.user-selected.read-only` | Choose a photo from the Mac's files. |
| Android / iOS | none for the gallery | The system photo picker gives the app only the photo the user picks, so no storage permission is needed. |
| iOS | none | Network status and HTTP need no runtime permission. |
| macOS | `com.apple.security.network.client` | The sandboxed app needs it for outgoing requests. |
| Web / Windows | none | |

See `android/app/src/main/AndroidManifest.xml` and `macos/Runner/*.entitlements`.

---

## Tests

```
test/
├── core/sync_scheduler_test.dart                       backoff, auto-retry, sync on reconnect, error path
├── core/app_snackbar_test.dart                         the Undo bar closes on its own
├── features/visits/data/visit_repository_impl_test.dart CRUD, sync success/failure/retry, no double upload,
│                                                        edit during upload not overwritten
├── features/visits/data/hive_visit_local_data_source_test.dart  real Hive: round-trip, survives restart, CRUD
├── features/visits/data/mock_visit_remote_data_source_test.dart  uploads never succeed without a network
├── features/visits/data/file_photo_storage_test.dart    photo files: save, replace, delete
├── features/visits/presentation/visits_bloc_test.dart   grouping by day, connectivity, delete + undo
├── features/visits/presentation/visit_form_cubit_test.dart  saving while online uploads straight away
├── features/visits/presentation/visits_page_test.dart   the real home screen: past days, screen sizes, reminder tap
├── features/visits/presentation/widgets_test.dart       VisitCard states, plain-language status, Tamil, OutcomeSelector
└── features/settings/settings_test.dart                model, reminders, permission denied, upload alerts,
                                                         language change re-translates reminders, weekday maths
```

**Manual offline check:** turn on airplane mode → log 3 visits (they show *Waiting*) → kill and reopen the app (still there) → turn airplane mode off → they flip to *Uploaded* without touching anything.

---

## How I used the coding agent

**The brief asks for Codex. I used Claude Code, the agent I already had set up.** I worked the way the brief describes:
I set the architecture, pushed back on the results, and asked for checks on a real phone instead of a simulator. That
testing found three real bugs, including visits showing *Uploaded* while offline. Each one is fixed and has a test.

## One thing I'd change

I'd build less. The core needed two screens and a trustworthy sync; I added settings, four languages, notifications and
photos before testing offline on a real phone, and that is where the real bugs were. Next time: core, real-device test, then extras.

## Where I stopped / what I'd do next

- **Real backend:** an HTTP data source (Dio) using `FlavorConfig.apiBaseUrl`, batched uploads, server-side idempotency on `id`.
- **Background sync:** WorkManager (Android) / BGTaskScheduler (iOS), so visits go out while the app is closed.
- **Adaptive navigation:** a NavigationRail and a history/reports section once there is more than one screen.
- **Native flavors:** Android `productFlavors` and iOS schemes for separate app ids and icons (today flavors are Dart entry points).
- **Deletes that sync:** a soft-delete "tombstone", so deleting a synced visit also removes it on the server.
- **Photo upload:** today the mock API is told `hasPhoto`; a real backend would get the JPEG as a multipart upload, retried with the visit.
