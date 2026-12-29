# Android native preview · 0.1.0 (1)

Native Java / Android Views, minimum Android 8 (API 26), compile and target API 36. AGP 8.9.2 / Gradle 8.11.1 / JDK 17. No third-party runtime or analytics SDK. Package: `io.github.helloasv.framedate`.

Build after installing Android SDK platform 36 and build-tools, and setting `ANDROID_HOME` (or private `local.properties`):

```powershell
./gradlew.bat :app:assembleDebug :app:bundleRelease
```

Release is unsigned until the owner supplies upload signing through private local/CI configuration. Never commit signing material. AAB build is not evidence of Play acceptance or installation.

The Gradle copy task includes only `shared/catalog.json`, `shared/season.webp`, `prototype/media/poetry.webp`, and `prototype/media/sunrise.jpg`. Art is cropped by catalog index. Public catalog updates must remain version 1 and reference only bundled art 0–7. Source repository changes require a new app build for new art.

Implemented: local event CRUD, ascending target-date sorting after pins, anniversary and leap rules, count-up, device/selected time zone, two language choices, CN/US/GB region calendar labels, privacy, SAF photo selection, JSON import/export, daily card priority, manual mood/weather, tomorrow intention, optional city weather, manual catalog refresh, small and medium widgets with user-triggered medium face switch and photo display, explicit notification opt-in and inexact local 9am reminders. D-1/D0 force the event widget face; day counts remain in place. Widget refresh is subject to Android scheduling and can be corrected by opening the app.

Events/settings use schema-versioned `events.json`, Android AtomicFile and an `events.previous.json` snapshot. Invalid/future data becomes read-only and raw source can be exported. Future schemas cannot be imported or overwritten. Photo URIs are local grants, not embedded in exported JSON; another device must reselect its photos. Android system backup is disabled. No automatic online requests: catalog and city-weather buttons have explicit user actions; city weather offers source/IP consent. Open-Meteo forecast is cached for returned calendar dates only, with manual fallback. Weather data by Open-Meteo.com, CC BY 4.0; noncommercial developer preview.

Remaining validation: actual Android SDK/AAB build, emulator and physical installation, font scaling/accessibility, layout captures, API26 and API36 behavior, half-hour/midnight/timezone/boot widget refresh, Doze and notification permission/revocation/force-stop delivery, large/corrupt/full-disk recovery. No production signing, Play upload or paid generation. No drag reorder, rich recurrence beyond annual, automated photo transfer, or automatic art download. Backups preserve data but disk-full/process-kill recovery has not been exercised. Four original daily illustrations plus four bundled seasonal samples are not a 365-day content library.

Validation evidence (2026-12-29): all six Java files compile with portable JDK 17 against a verified Android API 35 reference JAR and temporary R stubs; only deprecation notes. DateMath passes all 25 shared `tests/date-cases.json` cases with 61 assertions (validation, arithmetic, target, days, elapsed, completed years). This checks Java/API compatibility and date logic, not Android resource packaging. Gradle project configuration was blocked before evaluation by this Windows environment's Java loopback/UnixDomainSockets error, and no Android SDK is installed. Full AGP build, API36 packaging, signing and runtime checks remain pending. Tooling logs are local temporary build evidence; no local toolchain paths or binaries are bundled.

Global-region and original-text update: region defaults to `auto`, resolved from the selected IANA time zone through the catalog's optional `zones` table. Locale country is a fallback only for device time zone. Unknown and explicitly disabled regions resolve to `none`; there is no implicit CN calendar. The picker offers every catalog `days` country key with localized names, plus automatic/none; US is federal and GB is England & Wales. Home and widgets use the resolved region. Catalog downloads retain the 1 MiB limit.

Chinese is the initial card-language preference, with English selectable. Optional distinct `original` text is shown beside the artwork and Chinese verse, using measured Android StaticLayout with explicit LTR/RTL language direction; attribution, aside and source remain below. Original font shaping and layout need device verification. Foreground screens refresh on resume and every 15 seconds when their calendar date/time zone changes. Dialog editors remain open, preserving unsaved fields; historical daily-card selections stay historical. This is a foreground correction, not a promise of exact background scheduling.

A validated explicit schema-1 import can recover corrupt local data after preserving prior file bytes in an `events.recovery-<timestamp>.json` archive. Existing newer schemas remain protected even when validation fails. Imports remain whole-store replacement after confirmation. Recovery archives stay local and are not automatically erased. Disk-full and process-interruption recovery still require Android runtime validation.

Scoped validation: all six Java sources compile against the API35 reference; formatter is clean. Eight global-region/size-boundary assertions and 20 existing widget/catalog assertions pass. A standalone JVM storage smoke test cannot complete Android AtomicFile.finishWrite because the reference JAR requires Android native logging/file operations; no runtime storage success is claimed. Android emulator/phone tests remain required for recovery, foreground refresh/draft preservation, original-script shaping and widgets.
