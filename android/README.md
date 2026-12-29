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

Remaining validation includes physical installation, font scaling/accessibility, layout captures, API26 and API36 behavior, half-hour/midnight/timezone/boot widget refresh, Doze and notification permission/revocation/force-stop delivery, large/corrupt/full-disk recovery. No production signing, Play upload or paid generation. No drag reorder, rich recurrence beyond annual, automated photo transfer, or automatic art download. Backups preserve data but disk-full/process-kill recovery has not been exercised. Four original daily illustrations plus four bundled seasonal samples are not a 365-day content library.

The [API 36 Gradle build](https://github.com/helloasv/FrameDate/actions/runs/52459640816/job/162285151001) at 5a6374f produced a debug APK (1,305,391 bytes) and an unsigned release AAB (1,252,965 bytes). It verified the calendar, fonts and font notices in the APK. The signing key in this debug build is temporary. Play download sizes vary. All 25 date cases passed a Java reference test (61 assertions). The [API 35 navigation check](https://github.com/helloasv/FrameDate/actions/runs/52459640815) exercised the illustrated home screen, reading, settings and new-event form.

Global-region and original-text update: region defaults to `auto`, resolved from the selected IANA time zone through the catalog's optional `zones` table. Locale country is a fallback only for device time zone. Unknown and explicitly disabled regions resolve to `none`; there is no implicit CN calendar. The picker offers every catalog `days` country key with localized names, plus automatic/none; US is federal and GB is England & Wales. Home and widgets use the resolved region. Catalog downloads retain the 1 MiB limit.

Chinese is the initial card-language preference, with English selectable. Optional distinct `original` text is shown beside the artwork and Chinese verse, using measured Android StaticLayout with explicit LTR/RTL language direction; attribution, aside and source remain below. Original font shaping and layout need device verification. Foreground screens refresh on resume and every 15 seconds when their calendar date/time zone changes. Dialog editors remain open, preserving unsaved fields; historical daily-card selections stay historical. This is a foreground correction, not a promise of exact background scheduling.

A validated explicit schema-1 import can recover corrupt local data after preserving prior file bytes in an `events.recovery-<timestamp>.json` archive. Existing newer schemas remain protected even when validation fails. Imports remain whole-store replacement after confirmation. Recovery archives stay local and are not automatically erased. Disk-full and process-interruption recovery still require Android runtime validation.

Scoped validation: all six Java sources compile against the API35 reference; formatter is clean. Eight global-region/size-boundary assertions and 20 existing widget/catalog assertions pass. A standalone JVM storage smoke test cannot complete Android AtomicFile.finishWrite because the reference JAR requires Android native logging/file operations; no runtime storage success is claimed. Android emulator/phone tests remain required for recovery, foreground refresh/draft preservation, original-script shaping and widgets.

The Chinese daily reader places individual glyphs around the watercolor using the optional shared ink coordinates. It keeps a complete accessible reading in source order. The date stays at the upper right, and a short vermilion seal follows the writing. English and older records use flowing text. Sources & details on the right opens the original, translation, attribution, aside and holiday information. The home preview and widgets keep compact text.
