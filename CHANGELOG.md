# Changelog

All notable changes to the NexusHome project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.3] - 2026-12-30

### Added
- **Monthly Utility Bill Predictor & Carbon Offset Calculator (Sprint 05)**: Real-time OLS linear regression forecasting over 24-hour load telemetry and 6 months of historical billing tariffs with Time-of-Use rates and net-metering export credits.
- **EPA Carbon Offset Engine**: Computes cumulative billing-cycle and projected monthly CO2 savings in kg and lbs using the EPA 0.85 lbs CO2 / kWh baseline factor alongside monthly mature-tree equivalents.
- **SQLite v3 Billing Tariffs Registry**: Upgraded `AppDatabase` schema to version 3 with idempotent `onUpgrade` migration creating and seeding `billing_tariffs`, plus `BillingTariffModel` and `EnergyRepository` persistence.
- **Interactive Predictor UI & Tariff Configuration Sheet**: Added `UtilityBillPredictorCard` (USD/PKR live currency parity, 6-month trend bars, peak-tariff spike banner), dashed OLS trendline on `EnergyChart`, validated `ConfigureTariffSheet`, enriched `ShareAuditSheet` JSON/text exports, and live AI Copilot bill/carbon telemetry diagnostics.
- **Automated Test Expansion**: Added 7 unit tests (including in-memory SQLite v3 seeding verification) and 3 widget tests covering USD/PKR toggle, form validation, and 800x360 landscape layout safety.

## [1.0.2] - 2026-12-15

### Added
- **Multi-Zone Audio Grouping Controller (Sprint 04)**: Whole-home speaker synchronization across Living Room, Kitchen, and Patio zones with 0.0 ms Precision Time Protocol (PTP) latency drift.
- **MediaPlayer Entity & SQLite v2 Migration**: Added `media_players` table (`AppDatabase` v2 with idempotent `onUpgrade`) and `MediaPlayerRepository` wired through `GetIt`.
- **Matter Cast Native Bridge Calls**: Implemented `groupAudioZones`, `ungroupAudioZone`, `setZoneVolume`, `setGroupVolume`, and `toggleAudioPlayback` across Dart, Android Kotlin (`MainActivity.kt`), and iOS Swift (`AppDelegate.swift`).
- **Multi-Zone Audio Studio & Dashboard Sync Strip**: Added `MultiZoneAudioSheet`, `AudioSyncStrip`, `'Patio'` room filter, `'speaker'` device cards/commissioning support, and AI Copilot audio telemetry diagnostics.
- **Automated Test Expansion**: Added 7 unit tests and 3 widget tests verifying uniform group master volume, per-zone volume independence, group/ungroup leader reassignment, and 800x360 landscape safety.

## [1.0.1] - 2026-11-18

### Added
- **Emergency Priority Pipeline**: Sub-50ms automated emergency override for critical smoke, water leak, and carbon monoxide alarms.
- **Hardware Emergency Overrides**: Immediate egress unlocking of all perimeter deadbolts upon alarm detection.
- **Flood Mitigation**: Automatic closure and isolation of main water shutoff valves upon conductive sub-floor leak detection.
- **Evacuation Strobe**: High-visibility 2700K amber strobe (100% brightness) across all interior luminaires.
- **Persistent Audit Logging**: SQLite `emergency_events` table tracking timestamps, event severity, source beacons, and executed mitigation actions.
- **Emergency Alert UI Banner**: Non-blocking real-time alert container with instant dismiss and action status readouts.
- **Recruiter Debug Simulation**: Dedicated buttons to inject simulated smoke and water leak alarms directly from the debug drawer.
- **GitHub Actions Release Workflow**: Automated release workflow building `app-release.apk` and publishing assets to GitHub Releases.

## [1.0.0] - 2026-11-16

### Added
- Initial production release of NexusHome IoT Automation Ecosystem.
- Clean Architecture + MVVM foundation with Riverpod and GetIt.
- Native Android (Kotlin) & iOS (Swift) Matter / Thread mesh bridge and smart-meter telemetry EventChannel.
- Floorplan Hub, Matter Mesh Canvas, Real-Time Solar & Energy Analytics with `fl_chart`.
- Autonomous 25-sprint backlog and gatekeeper verification protocol.
- Sprint 01: EV Charger Smart Off-Peak Scheduler with 6A-32A dynamic current modulation.
- Sprint 02: Circadian Adaptive Lighting Curve Engine with astronomical solar angle solver.
