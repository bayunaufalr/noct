# NOCT PATCH 17 — Changelog

- Added controlled 4×3-minute aerobic interval template inspired by interval training; not the full high-intensity adult Norwegian 4×4 protocol.
- Added a safety note for optional 12-minute test target and coach/adult guidance.
- Strength progress now includes completed sessions, checked exercises and planned sets from completed workout checklists.
- Strength custom program input is limited to 1–4 sets, 8–12 reps or 10–60 seconds, and 60–180 seconds rest; new plans default to 2 sets × 10 reps.
- Heart-rate threshold alarm requires a connected Bluetooth sensor, warns when BPM reaches the selected value, and becomes inactive for the rest of a live session after disconnection; stale BPM is cleared and reconnection does not reactivate it. The alarm does not control running speed.
- Study/run/strength scheduled reminders request notification permission and return an explicit false result if permission/platform does not allow scheduling.
- Study and strength screens show honest reminders status when scheduling is unavailable.
- The Sport Record chooser labels the activity “Latihan otot / kekuatan”.
- Preserved PacER notifications, existing running notifications, strength and study reminders, and the hidden state of old CBT communication panels.
- Study-plan reminders are cancelled when a plan is checked complete and rescheduled if it is reopened and its date remains in the future.
- Short shuttle-run GPS recording is omitted because phone GPS is not reliable for repeated short turns and deceleration.
- App version: 2.4.12+52.

- Reintegrated the original VoltStride reminder planner into Olahraga > Lainnya and the expandable navigation.
- Added strength category migration so legacy strength reminders are not mislabeled as running.
- Migrated legacy strength-program goal labels to the neutral “Kekuatan dan fungsi otot” goal when editing.

- Analyzer excludes archived `legacy_sources/**` without deleting those source references.
- Cloud GPS-history gzip compression uses the cross-platform `archive` codec, preserving the existing `gz1:` payload format.
- Android notification Gradle desugaring is enabled in the app build file; manifest permission and receivers were already present.
- OSM map attribution migrated to a compact visible layer; flutter_map 8.4 deprecation warnings removed.
