# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.1] - 2026-12-15

### Fixed
- **App stuck at startup on Android 12 and older** ([#1](https://github.com/Dhaval-Chandegara/fl_network_inspector/issues/1)): opening the database threw `Queries can be performed using SQLiteDatabase query or rawQuery methods only` with `sqflite_android` older than 2.4.5.
- `NetworkInspector.initialize()` no longer throws when the database cannot be opened. It logs the error and keeps records in memory.

## [1.2.0] - 2026-11-23

### Added
- **Flutter & Dependency Compatibility Matrix**: Added two-tier SDK (`Flutter >=3.10.0`, `3.22.0` & `3.50.1` CI baselines, `Dart >=3.0.0 <4.0.0`) and ecosystem dependency compatibility tables to `README.md`.
- **Dependency Conflict Troubleshooting Guide**: Added PubGrub diagnostics, a `dependency_overrides` warning callout, and collapsible conflict resolution recipes (`intl`, `share_plus`, `dio`, and Desktop SQLite FFI) to `README.md`.
- **Multi-Platform Example Guide**: Authored `example/README.md` with setup, execution commands, storage behavior, and inspection trigger guidance across Mobile (Android & iOS), Desktop (macOS, Windows, Linux), and Flutter Web.
- **Multi-Version Resolution Tooling**: Added `tool/verify_lowest_bounds.sh`, `tool/verify_consumer_resolution.sh`, and `tool/verify_pana.sh` for automated lower-bound, consumer resolution, and pub.dev packaging/pana verification.

### Changed
- **Widened Dependency Constraints**: Broadened version bounds across all 9 dependencies to prevent transitive PubGrub conflicts in host applications:
  - `share_plus: ">=11.0.0 <14.0.0"`
  - `sensors_plus: ">=6.0.0 <8.0.0"`
  - `intl: ">=0.18.0 <0.21.0"`
  - `sqflite: ">=2.2.0 <3.0.0"`
  - `sqflite_common_ffi: ">=2.2.0 <3.0.0"`
  - `uuid: ^4.0.0`
  - `path: ">=1.8.0 <2.0.0"`
  - `dio: ">=5.2.0 <6.0.0"`
  - `http: ">=1.0.0 <2.0.0"`
- **Quick Start & Discovery Metadata**: Restructured `README.md` Quick Start into a progressive 3-step setup targeting `^1.2.0` and refined `pubspec.yaml` `topics` to `network`, `http`, `dio`, `inspector`, `debugging`.

### Migration Guide
- **Zero Breaking Changes**: Milestone v1.2 is 100% backward-compatible with all v1.0.x and v1.1.x releases. All public APIs (`NetworkInspector`, `NetworkInspectorDioInterceptor`, `NetworkInspectorHttpClient`, `NetworkInspectorWrapper`, `NetworkInspectorConfig`) retain identical signatures.

#### Upgrade Checklist
1. Update `pubspec.yaml` to `fl_network_inspector: ^1.2.0`.
2. Remove any obsolete `dependency_overrides` for `intl`, `share_plus`, or `sensors_plus`.
3. Run `flutter pub get`.

## [1.0.1] - 2026-11-06

### Added
- **Visual Assets & Documentation**:
  - Added visual screenshot assets (`screenshots/1.jpeg` through `screenshots/7.jpeg`) showcasing request listing, filter sheet, details overview, request/response headers & body inspection, error diagnostics, and native share export.
  - Configured `screenshots` metadata in `pubspec.yaml` enabling package screenshot previews on pub.dev.
  - Added screenshots gallery to `README.md` with visual previews and descriptions.

## [1.0.0] - 2026-11-04

### Added
- **Core Architecture & Facade**:
  - `NetworkInspector` facade singleton with thread-safe lifecycle control (`initialize`, `open`, `flush`, `dispose`).
  - Immutable domain models: `NetworkRecord`, `PayloadData`, `MultipartEntry`, `HttpErrorDetails`, `RecordFilter`, and `RecordSort`.
  - Configurable `NetworkInspectorConfig` with release mode safety guard (compiles to zero-overhead no-op in `kReleaseMode` unless `enabled: true` explicitly passed).
  - Sensitive header and body field redaction engine (`Authorization`, `Cookie`, `apiKey`, `password`, `token`, etc.) with customizable rules.
  - Safe payload truncation with configurable 1MB default limits and `[Body truncated at 1MB]` warnings to eliminate Out-Of-Memory crashes.
- **Embedded SQLite Storage**:
  - `SqliteNetworkInspectorRepository` utilizing native `sqflite` on iOS/Android/macOS and `sqflite_common_ffi` on desktop/tests.
  - Non-blocking batch write buffer queue (`WriteBufferQueue`) with micro-task debounce and auto-flush on queries.
  - Sub-millisecond indexed SQL filtering across URL, endpoint, HTTP method, status code, duration, and date ranges.
  - Automatic database migrations and LRU/FIFO record pruning preserving the newest configured capacity (`maxRecords`).
  - `InMemoryNetworkInspectorRepository` fallback for Flutter Web and test environments.
- **Transparent Network Capture & Interceptors**:
  - Global `HttpOverrides` chaining (`InspectorHttpOverrides` via `NetworkInspector.startAutoCapture()`) capturing `dart:io` `HttpClient` traffic without breaking host app proxies or SSL configurations.
  - Dedicated `NetworkInspectorDioInterceptor` adapter for Dio 5.x apps.
  - Dedicated `NetworkInspectorHttpClient` adapter for `package:http` apps.
  - Non-destructive single-subscription stream tapping (`StreamTapTransformer`) preventing "Stream has already been listened to" runtime errors.
  - Synthetic tracking headers (`x-fl-net-inspector-tracked-id`) for zero-duplicate logging across nested interceptors.
  - Multipart upload metadata capture (file name, parameter, MIME type, byte size) omitting raw file binaries to prevent disk bloat.
  - Two-phase manual request tracker (`NetworkInspector.startRequest`) and one-shot manual logger (`NetworkInspector.logApi`).
- **In-App Inspector UI**:
  - Material 3 listing screen with HTTP method badges, status code indicators, durations, timestamps, and payload sizes.
  - Real-time debounced search (300ms) and multi-parameter filter sheet (methods, status codes, errors-only, duration bounds, date ranges).
  - 4-tab details screen: Overview, Request, Response, and Error with Header Summary Card.
  - Syntax-highlighted JSON viewer with 2-space indentation, Raw/Pretty mode toggle, and isolate-based formatting for payloads > 50KB.
  - 48px touch-target clipboard copy buttons with confirmation SnackBars.
  - Terminal-executable cURL command generator with line continuations and safe bash quote escaping.
  - Native multi-format share sheet export (Markdown, cURL, JSON) with iPadOS `RenderBox` anchor origin crash protection.
  - In-app Theme toggle (Light / Dark / System).
- **Shake Gesture & Developer Experience**:
  - Hardware accelerometer shake detection via `sensors_plus` isolating dynamic user motion by subtracting static gravity (`userAccelerometerEventStream()`).
  - Automatic battery optimization: pauses sensor sampling on app backgrounding and resumes on foregrounding via `WidgetsBindingObserver`.
  - Configurable shake sensitivity threshold (default 15.0 m/s²) and debounce cooldown (default 1500ms).
  - Transparent `NetworkInspectorWrapper` root widget with zero layout side effects.
  - Programmatic `NetworkInspector.open([BuildContext? context])` with navigator key resolution cascade and reentrancy guard.
- **Platform & Modern OS Readiness**:
  - Android 15 & 16 compatibility with edge-to-edge transparent system navigation bar padding and 16 KB page-size support (`useLegacyPackaging = false`).
  - Desktop FFI support on macOS, Windows, and Linux.
  - Flutter Web support with graceful in-memory storage fallback.
- **Documentation & Metadata**:
  - Complete public API dartdoc documentation with 0 errors and 0 warnings.
  - Comprehensive README with quick start guide, client setup examples, and platform support matrix.
  - Valid MIT license with copyright attribution.

## [0.1.0] - 2026-11-02

### Added
- **Core Architecture & Foundation**:
  - `NetworkInspector` facade singleton with thread-safe lifecycle control (`initialize`, `open`, `flush`, `dispose`).
  - Immutable domain models: `NetworkRecord`, `PayloadData`, `MultipartEntry`, `HttpErrorDetails`, and `RecordFilter`.
  - Configurable `NetworkInspectorConfig` with release mode safety guard (compiles to no-op in `kReleaseMode` unless `enabled: true` explicitly forced).
  - Sensitive header and body field redaction engine (`Authorization`, `Cookie`, `apiKey`, `password`, `token`, etc.) with customizable rules.
  - Safe payload truncation with configurable 1MB default limits and `[Body truncated at 1MB]` warnings to eliminate Out-Of-Memory crashes.
- **Embedded SQLite Storage**:
  - `SqliteNetworkInspectorRepository` utilizing native `sqflite` on iOS/Android/macOS and `sqflite_common_ffi` on desktop/tests.
  - Non-blocking batch write buffer queue (`WriteBufferQueue`) with micro-task debounce and auto-flush on queries.
  - Sub-millisecond indexed SQL filtering across URL, endpoint, HTTP method, status code, duration, and date ranges.
  - Automatic database migrations and LRU/FIFO record pruning preserving the newest configured capacity (`maxRecords`).
  - `InMemoryNetworkInspectorRepository` fallback for Flutter Web and test environments.
- **Transparent Network Capture & Interceptors**:
  - Global `HttpOverrides` chaining (`InspectorHttpOverrides` via `NetworkInspector.startAutoCapture()`) capturing `dart:io` `HttpClient` traffic without breaking host app proxies or SSL configurations.
  - Dedicated `NetworkInspectorDioInterceptor` adapter for Dio 5.x apps.
  - Dedicated `NetworkInspectorHttpClient` adapter for `package:http` apps.
  - Non-destructive single-subscription stream tapping (`StreamTapTransformer`) preventing "Stream has already been listened to" runtime errors.
  - Synthetic tracking headers (`x-fl-net-inspector-tracked-id`) for zero-duplicate logging across nested interceptors.
  - Multipart upload metadata capture (file name, parameter, MIME type, byte size) omitting raw file binaries to prevent disk bloat.
  - Two-phase manual request tracker (`NetworkInspector.startRequest`) and one-shot manual logger (`NetworkInspector.logApi`).
- **In-App Inspector UI**:
  - Material 3 listing screen with HTTP method badges, status code indicators, durations, timestamps, and payload sizes.
  - Real-time debounced search (300ms) and multi-parameter filter sheet (methods, status codes, errors-only, duration bounds, date ranges).
  - 4-tab details screen: Overview, Request, Response, and Error with Header Summary Card.
  - Syntax-highlighted JSON viewer with 2-space indentation, Raw/Pretty mode toggle, and isolate-based formatting for payloads > 50KB.
  - 48px touch-target clipboard copy buttons with confirmation SnackBars.
  - Terminal-executable cURL command generator with line continuations and safe bash quote escaping.
  - Native multi-format share sheet export (Markdown, cURL, JSON) with iPadOS `RenderBox` anchor origin crash protection.
  - In-app Theme toggle (Light / Dark / System).
- **Shake Gesture & Developer Experience**:
  - Hardware accelerometer shake detection via `sensors_plus` isolating dynamic user motion by subtracting static gravity (`userAccelerometerEventStream()`).
  - Automatic battery optimization: pauses sensor sampling on app backgrounding and resumes on foregrounding via `WidgetsBindingObserver`.
  - Configurable shake sensitivity threshold (default 15.0 m/s²) and debounce cooldown (default 1500ms).
  - Transparent `NetworkInspectorWrapper` root widget with zero layout side effects.
  - Programmatic `NetworkInspector.open([BuildContext? context])` with navigator key resolution cascade and reentrancy guard.
- **Example App & Multi-Tier Testing**:
  - Interactive reference example app in `example/`.
  - 100% automated test pass rate across 207 unit, integration, and widget tests.
