import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../config/network_inspector_config.dart';
import '../interceptor/platform/http_capture_platform.dart';
import '../logging/manual_logger.dart';
import '../logging/network_request_tracker.dart';
import '../logging/no_op_network_request_tracker.dart';
import '../models/http_error_details.dart';
import '../repository/in_memory_network_inspector_repository.dart';
import '../repository/network_inspector_repository.dart';
import '../repository/sqlite_network_inspector_repository.dart';
import '../shake/shake_detector.dart';
import '../storage/platform/ffi_init.dart';
import '../ui/network_inspector_screen.dart';

/// Public singleton facade for initializing and accessing the Flutter Network Inspector.
final class NetworkInspector {
  NetworkInspector._();

  static NetworkInspectorConfig _currentConfig = const NetworkInspectorConfig();
  static bool _isInitialized = false;
  static bool _isOpen = false;
  static NetworkInspectorRepository? _repository;
  static GlobalKey<NavigatorState>? _wrapperNavigatorKey;
  static ShakeDetector? _standaloneShakeDetector;

  /// Default root navigator key provided out of the box for contextless opening.
  ///
  /// Can be passed to `MaterialApp(navigatorKey: NetworkInspector.navigatorKey)` to enable
  /// shake-to-open and programmatic invocation without passing a [BuildContext].
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Internal registration for wrapper-provided navigator key. Not public API.
  static void registerWrapperNavigatorKey(GlobalKey<NavigatorState>? key) {
    _wrapperNavigatorKey = key;
  }

  /// Internal unregistration for wrapper-provided navigator key. Not public API.
  static void unregisterWrapperNavigatorKey([GlobalKey<NavigatorState>? key]) {
    if (key == null || _wrapperNavigatorKey == key) {
      _wrapperNavigatorKey = null;
    }
  }

  /// Initializes the Network Inspector with the specified [config] and optional [repository].
  ///
  /// If [NetworkInspectorConfig.enabled] is false (e.g. in release mode by default), storage
  /// and interceptor pipelines remain disabled.
  /// If [repository] is provided, it is used directly (useful for tests or custom backends).
  /// Otherwise, routes to [InMemoryNetworkInspectorRepository] on Web or when [NetworkInspectorConfig.enableDatabase]
  /// is false, or to [SqliteNetworkInspectorRepository] with desktop FFI initialization.
  /// If the database cannot be opened, falls back to
  /// [InMemoryNetworkInspectorRepository] instead of throwing.
  static Future<void> initialize({
    NetworkInspectorConfig config = const NetworkInspectorConfig(),
    NetworkInspectorRepository? repository,
  }) async {
    _currentConfig = config;
    _isInitialized = true;

    if (!config.enabled) {
      _repository = null;
      return;
    }

    if (repository != null) {
      _repository = repository;
    } else if (kIsWeb || !config.enableDatabase) {
      _repository =
          InMemoryNetworkInspectorRepository(maxRecords: config.maxRecords);
    } else {
      try {
        initDesktopFfiIfRequired();
        final sqliteRepo =
            SqliteNetworkInspectorRepository(maxRecords: config.maxRecords);
        await sqliteRepo.initialize();
        _repository = sqliteRepo;
      } catch (error) {
        // A debugging tool must never stop the host app from starting.
        if (kDebugMode) {
          debugPrint(
            '[NetworkInspector] Database unavailable, keeping records in memory: $error',
          );
        }
        _repository =
            InMemoryNetworkInspectorRepository(maxRecords: config.maxRecords);
      }
    }

    if (config.enableAutoCapture && !kIsWeb) {
      startAutoCapture();
    }

    if (config.enableShakeDetection && !kIsWeb) {
      _standaloneShakeDetector = ShakeDetector(
        onShake: () => open(),
        threshold: config.shakeThreshold,
        debounceMs: config.shakeDebounceMs,
      );
      _standaloneShakeDetector!.start();
    }
  }

  /// Installs global [HttpOverrides] for transparent dart:io HTTP capture.
  static void startAutoCapture() {
    if (!isEnabled || kIsWeb) return;
    installHttpOverrides(_currentConfig);
  }

  /// Restores pre-existing [HttpOverrides], cleanly detaching dart:io interception.
  static void stopAutoCapture() {
    restoreHttpOverrides();
  }

  /// Executes [body] within a Zone configured with `InspectorHttpOverrides`.
  static R runZoned<R>(R Function() body) {
    if (!isEnabled || kIsWeb) return body();
    return runWithHttpOverrides(body, _currentConfig);
  }

  /// Public static one-shot manual logging API for completed HTTP calls.
  static Future<void> logApi({
    required String method,
    required String url,
    int? statusCode,
    Map<String, dynamic>? requestHeaders,
    Map<String, dynamic>? responseHeaders,
    Object? requestBody,
    Object? responseBody,
    Duration? duration,
    DateTime? timestamp,
    HttpErrorDetails? error,
  }) async {
    if (!isEnabled || _repository == null) return;
    await ManualLogger.logApi(
      repository: _repository!,
      config: _currentConfig,
      method: method,
      url: url,
      statusCode: statusCode,
      requestHeaders: requestHeaders,
      responseHeaders: responseHeaders,
      requestBody: requestBody,
      responseBody: responseBody,
      duration: duration,
      timestamp: timestamp,
      error: error,
    );
  }

  /// Public two-phase request tracking API returning a [NetworkRequestTracker].
  static NetworkRequestTracker startRequest({
    required String method,
    required String url,
    Map<String, dynamic>? headers,
    Object? body,
    DateTime? timestamp,
  }) {
    if (!isEnabled || _repository == null) {
      return const NoOpNetworkRequestTracker();
    }
    return ManualLogger.startRequest(
      repository: _repository!,
      config: _currentConfig,
      method: method,
      url: url,
      headers: headers,
      body: body,
      timestamp: timestamp,
    );
  }

  /// Alias for [startRequest] providing convenient request tracking.
  static NetworkRequestTracker logRequest({
    required String method,
    required String url,
    Map<String, dynamic>? headers,
    Object? body,
    DateTime? timestamp,
  }) =>
      startRequest(
        method: method,
        url: url,
        headers: headers,
        body: body,
        timestamp: timestamp,
      );

  /// Logs a standalone or linked network failure.
  static Future<void> logError({
    String? id,
    required String method,
    required String url,
    required Object error,
    StackTrace? stackTrace,
    int? statusCode,
    Map<String, dynamic>? headers,
    Object? body,
  }) async {
    if (!isEnabled || _repository == null) return;
    await ManualLogger.logError(
      repository: _repository!,
      config: _currentConfig,
      id: id,
      method: method,
      url: url,
      error: error,
      stackTrace: stackTrace,
      statusCode: statusCode,
      headers: headers,
      body: body,
    );
  }

  /// Returns the active data access repository, or `null` if disabled.
  static NetworkInspectorRepository? get repository => _repository;

  /// Returns the current active configuration.
  static NetworkInspectorConfig get currentConfig => _currentConfig;

  /// Returns whether the inspector is enabled and active in this runtime environment.
  static bool get isEnabled => _currentConfig.enabled;

  /// Returns whether [initialize] has been explicitly called.
  static bool get isInitialized => _isInitialized;

  /// Returns whether the inspector UI screen is currently open.
  static bool get isOpen => _isOpen;

  /// Opens the network inspector UI full-screen using provided [context], configured [NetworkInspectorConfig.navigatorKey], or registered wrapper key.
  ///
  /// Ignored if inspector is disabled (![isEnabled]) or already open ([isOpen]).
  static Future<void> open([BuildContext? context]) async {
    if (!isEnabled || _isOpen) return;

    NavigatorState? navigator;
    if (context != null) {
      navigator = Navigator.maybeOf(context, rootNavigator: true) ??
          Navigator.maybeOf(context);
    }
    navigator ??= _currentConfig.navigatorKey?.currentState ??
        _wrapperNavigatorKey?.currentState ??
        navigatorKey.currentState;

    if (navigator == null) {
      if (kDebugMode) {
        debugPrint(
          '[NetworkInspector] navigatorKey not found. Pass context to NetworkInspector.open(context) or configure navigatorKey.',
        );
      }
      return;
    }

    _isOpen = true;
    try {
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (context) => const NetworkInspectorScreen(),
          fullscreenDialog: true,
        ),
      );
    } finally {
      _isOpen = false;
    }
  }

  /// Flushes any pending in-memory write buffer queue entries to durable storage.
  static Future<void> flush() async {
    await _repository?.flush();
  }

  /// Disposes the active repository and resets inspector state.
  static Future<void> dispose() async {
    stopAutoCapture();
    _standaloneShakeDetector?.dispose();
    _standaloneShakeDetector = null;
    _wrapperNavigatorKey = null;
    await _repository?.dispose();
    _repository = null;
    _isInitialized = false;
    _isOpen = false;
  }

  /// Resets configuration, repository, and state to uninitialized defaults (for testing purposes).
  @visibleForTesting
  static void resetForTesting() {
    stopAutoCapture();
    _standaloneShakeDetector?.dispose();
    _standaloneShakeDetector = null;
    _wrapperNavigatorKey = null;
    _repository?.dispose();
    _repository = null;
    _currentConfig = const NetworkInspectorConfig();
    _isInitialized = false;
    _isOpen = false;
  }
}
