import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/adb_device.dart';
import '../models/quality_preset.dart';
import '../models/scrcpy_config.dart';
import '../models/service_result.dart';
import '../services/scrcpy_service.dart';
import 'settings_provider.dart';

class ScrcpyProvider extends ChangeNotifier {
  final ScrcpyService _service = ScrcpyService();

  List<AdbDevice> _devices = [];
  AdbDevice? _selectedDevice;
  ScrcpyConfig _config = ScrcpyConfig();
  bool _isScanning = false;
  bool _isRunning = false;
  bool _isPathConfigured = false;
  bool _isAdbAvailable = false;
  bool _isWaylandSession = false;
  String? _scrcpyVersion;
  int _selectedNavIndex = 0;
  final List<String> _logs = [];
  Timer? _autoRefreshTimer;
  StreamSubscription<String>? _logSub;
  StreamSubscription<bool>? _runSub;
  bool _disposed = false;

  ServiceErrorCode? _lastErrorCode;
  String? _lastErrorDetail;

  List<String> _cachedApps = [];
  bool _isAppsFetched = false;
  SettingsProvider? _settings;
  String? _lastProfileName;
  bool _isFetchingApps = false;
  bool _isInstallingApk = false;

  ScrcpyService get service => _service;
  List<AdbDevice> get devices => _devices;
  AdbDevice? get selectedDevice => _selectedDevice;
  ScrcpyConfig get config => _config;
  bool get isScanning => _isScanning;
  bool get isRunning => _isRunning;
  bool get isPathConfigured => _isPathConfigured;
  bool get isAdbAvailable => _isAdbAvailable;
  bool get isWaylandSession => _isWaylandSession;
  String? get scrcpyVersion => _scrcpyVersion;
  int get selectedNavIndex => _selectedNavIndex;
  List<String> get logs => _logs;
  String get scrcpyPath => _service.scrcpyPath;
  String get adbPath => _service.adbPath;
  ServiceErrorCode? get lastErrorCode => _lastErrorCode;
  String? get lastErrorDetail => _lastErrorDetail;
  QualityPreset? get activePreset => QualityPreset.detectFrom(_config);

  List<String> get cachedApps => _cachedApps;
  bool get isAppsFetched => _isAppsFetched;
  bool get isFetchingApps => _isFetchingApps;
  bool get isInstallingApk => _isInstallingApk;

  ScrcpyProvider() {
    _isWaylandSession = ScrcpyService.detectWaylandSession();
    _init();
    _logSub = _service.logStream.listen((log) {
      _logs.add(log);
      if (_logs.length > 1000) {
        _logs.removeRange(0, _logs.length - 1000);
      }
      _safeNotify();
    });
    _runSub = _service.runningStream.listen((running) {
      _isRunning = running;
      _safeNotify();
    });

    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _autoRefreshDevices(),
    );
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void clearError() {
    if (_lastErrorCode != null || _lastErrorDetail != null) {
      _lastErrorCode = null;
      _lastErrorDetail = null;
      _safeNotify();
    }
  }

  void _setError(ServiceErrorCode code, [String? detail]) {
    _lastErrorCode = code;
    _lastErrorDetail = detail;
    _safeNotify();
  }

  Future<void> _autoRefreshDevices() async {
    if (!_isAdbAvailable || _isScanning || _disposed) return;
    try {
      final newDevices = await _service.listDevices();
      final changed =
          _devices.length != newDevices.length ||
          !_devicesMatch(_devices, newDevices);
      if (changed) {
        _devices = newDevices;

        if (_selectedDevice != null &&
            !_devices.any((d) => d.serial == _selectedDevice!.serial)) {
          _selectedDevice = null;
          _clearCachedApps();
        }

        if (_selectedDevice == null && _devices.length == 1) {
          _selectedDevice = _devices.first;
        }
        _safeNotify();
      }
    } catch (e) {
      _logs.add('[ERR] Auto-refresh error: $e');
      if (_logs.length > 1000) _logs.removeRange(0, _logs.length - 1000);
      _safeNotify();
    }
  }

  bool _devicesMatch(List<AdbDevice> a, List<AdbDevice> b) {
    if (a.length != b.length) return false;
    final aMap = {for (var d in a) d.serial: d};
    final bMap = {for (var d in b) d.serial: d};
    for (final serial in aMap.keys) {
      if (bMap[serial]?.state != aMap[serial]?.state) return false;
    }
    return true;
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPath = prefs.getString('scrcpy_path');

    if (savedPath != null && savedPath.isNotEmpty) {
      final res = _service.setScrcpyPath(savedPath);
      if (res.isSuccess) {
        await _syncHealthAndRefresh(savePath: false);
        return;
      }
    }

    await autoDetectTools();
  }

  Future<bool> autoDetectTools() async {
    final detected = await _service.autoDetect();
    await _syncHealthAndRefresh(savePath: detected);
    return detected;
  }

  Future<void> _syncHealthAndRefresh({bool savePath = false}) async {
    final health = await _service.runHealthCheck();
    _isPathConfigured = health.scrcpyFound;
    _isAdbAvailable = health.adbFound;
    _isWaylandSession = health.isWaylandSession;
    _scrcpyVersion = health.scrcpyVersion;

    if (savePath && health.scrcpyPath.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('scrcpy_path', health.scrcpyPath);
    }

    _safeNotify();
    if (_isAdbAvailable) {
      await refreshDevices();
    }
  }

  Future<ServiceResult<bool>> setScrcpyPath(String path) async {
    final res = _service.setScrcpyPath(path);
    if (!res.isSuccess) {
      _setError(res.errorCode!, res.detail);
      return ServiceResult.fail(res.errorCode!, res.detail);
    }
    clearError();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('scrcpy_path', _service.scrcpyPath);
    await _syncHealthAndRefresh(savePath: false);
    return ServiceResult.ok(true);
  }

  Future<void> refreshDevices() async {
    if (!_isAdbAvailable) {
      await autoDetectTools();
      if (!_isAdbAvailable) return;
    }
    _isScanning = true;
    _safeNotify();

    _devices = await _service.listDevices();

    if (_selectedDevice != null) {
      final updated = _devices.where((d) => d.serial == _selectedDevice!.serial);
      if (updated.isEmpty) {
        _selectedDevice = null;
        _clearCachedApps();
      } else {
        _selectedDevice = updated.first;
      }
    }

    if (_selectedDevice == null && _devices.length == 1) {
      _selectedDevice = _devices.first;
    }

    _isScanning = false;
    _safeNotify();
  }

  void selectDevice(AdbDevice? device) {
    if (_selectedDevice?.serial != device?.serial) {
      _clearCachedApps();
      clearError();
    }
    _selectedDevice = device;
    _safeNotify();
  }

  void applyPreset(QualityPreset preset) {
    _config = preset.applyTo(_config);
    _settings?.saveActiveConfig(_config.copyWith());
    clearError();
    _safeNotify();
    _restartIfRunning();
  }

  Future<ServiceResult<bool>> connectWifi(String ip, {int port = 5555}) async {
    final result = await _service.connectWifi(ip, port: port);
    if (result.isSuccess) {
      clearError();
      await Future.delayed(const Duration(milliseconds: 500));
      await refreshDevices();
    } else if (result.errorCode != null) {
      _setError(result.errorCode!, result.detail);
    }
    return result;
  }

  Future<bool> pairDevice(String ip, int port, String code) async {
    final res = await _service.pairDevice(ip, port, code);
    if (!res.isSuccess && res.errorCode != null) {
      _setError(res.errorCode!, res.detail);
    }
    return res.isSuccess;
  }

  String buildWirelessDebugQrPayload({
    required String pairingCode,
    String serviceName = ScrcpyService.defaultQrServiceName,
  }) {
    return _service.buildWirelessDebugQrPayload(
      pairingCode: pairingCode,
      serviceName: serviceName,
    );
  }

  Future<bool> connectWithQrCode({
    required String pairingCode,
    String serviceName = ScrcpyService.defaultQrServiceName,
  }) async {
    final result = await _service.connectWithQrPairing(
      pairingCode: pairingCode,
      serviceName: serviceName,
    );
    if (result.isSuccess) {
      clearError();
      await Future.delayed(const Duration(milliseconds: 500));
      await refreshDevices();
      return true;
    }
    if (result.errorCode != null) {
      _setError(result.errorCode!, result.detail);
    }
    return false;
  }

  Future<bool> switchToTcpip(String serial, {int port = 5555}) =>
      _service.tcpipMode(serial, port: port);

  Future<String?> getDeviceIp(String serial) => _service.getDeviceIp(serial);

  Future<void> disconnectWifi(String address) async {
    await _service.disconnectWifi(address);
    await refreshDevices();
  }

  Future<ServiceResult<bool>> startMirror() async {
    clearError();
    if (!_isPathConfigured) {
      _setError(ServiceErrorCode.scrcpyNotFound);
      return ServiceResult.fail(ServiceErrorCode.scrcpyNotFound);
    }
    if (_selectedDevice == null) {
      _setError(ServiceErrorCode.noDeviceSelected);
      return ServiceResult.fail(ServiceErrorCode.noDeviceSelected);
    }

    final device = _selectedDevice!;
    if (device.isUnauthorized) {
      _setError(ServiceErrorCode.deviceUnauthorized);
      return ServiceResult.fail(ServiceErrorCode.deviceUnauthorized);
    }
    if (device.isOffline) {
      _setError(ServiceErrorCode.deviceOffline);
      return ServiceResult.fail(ServiceErrorCode.deviceOffline);
    }
    if (!_devices.any((d) => d.serial == device.serial)) {
      _setError(ServiceErrorCode.noDeviceSelected);
      return ServiceResult.fail(ServiceErrorCode.noDeviceSelected);
    }

    if (_restartCompleter != null && !_restartCompleter!.isCompleted) {
      await _restartCompleter!.future;
    }

    if (_isRunning || _service.isRunning) {
      await _service.stop();
    }

    final res = await _service.start(device.serial, _config);
    if (!res.isSuccess && res.errorCode != null) {
      _setError(res.errorCode!, res.detail);
    }
    return res;
  }

  Future<void> stopMirror() async {
    await _service.stop();
  }

  void updateConfig(ScrcpyConfig Function(ScrcpyConfig) updater) {
    _config = updater(_config);
    _settings?.saveActiveConfig(_config.copyWith());
    _safeNotify();
    _restartIfRunning();
  }

  void updateConfigSilent(ScrcpyConfig Function(ScrcpyConfig) updater) {
    _config = updater(_config);
  }

  void commitConfig() {
    _settings?.saveActiveConfig(_config.copyWith());
    _safeNotify();
    _restartIfRunning();
  }

  void syncWithSettings(SettingsProvider settings) {
    if (_settings == null || _lastProfileName != settings.activeProfileName) {
      _settings = settings;
      _lastProfileName = settings.activeProfileName;
      _config = settings.getActiveConfig().copyWith();
      _safeNotify();
      _restartIfRunning();
    } else {
      _settings = settings;
    }
  }

  void revertConfig(ScrcpyConfig snapshot) {
    _config = snapshot;
    _safeNotify();
  }

  void resetConfig() {
    _config = ScrcpyConfig();
    _settings?.saveActiveConfig(_config.copyWith());
    _safeNotify();
    _restartIfRunning();
  }

  void resetSingleConfigKey(String configKey) {
    _config.resetSingleConfig(configKey);
    _settings?.saveActiveConfig(_config.copyWith());
    _safeNotify();
    _restartIfRunning();
  }

  Completer<void>? _restartCompleter;
  bool _restartPending = false;

  Future<void> _restartIfRunning() async {
    if (!_isRunning && !_service.isRunning) return;
    if (_selectedDevice == null) return;

    if (_restartCompleter != null && !_restartCompleter!.isCompleted) {
      _restartPending = true;
      await _restartCompleter!.future;
      return;
    }

    _restartCompleter = Completer<void>();
    try {
      do {
        _restartPending = false;
        final device = _selectedDevice;
        if (device == null) break;
        await _service.stop();
        if (!_devices.any((d) => d.serial == device.serial)) break;
        if (_selectedDevice?.serial != device.serial) break;

        final res = await _service.start(device.serial, _config);
        if (!res.isSuccess) {
          _logs.add('[ERR] Failed to restart scrcpy during config update.');
          if (_logs.length > 1000) _logs.removeRange(0, _logs.length - 1000);
          if (res.errorCode != null) _setError(res.errorCode!, res.detail);
        }
      } while (_restartPending);
    } finally {
      _restartCompleter!.complete();
      _restartCompleter = null;
    }
  }

  void setNavIndex(int index) {
    _selectedNavIndex = index;
    _safeNotify();
  }

  void clearLogs() {
    _logs.clear();
    _service.clearLogs();
    _safeNotify();
  }

  Future<List<String>> listApps() async {
    if (_selectedDevice == null) return [];
    return _service.listApps(_selectedDevice!.serial);
  }

  Future<void> fetchAndCacheApps() async {
    if (_selectedDevice == null) return;
    _isFetchingApps = true;
    _safeNotify();
    try {
      _cachedApps = await _service.listApps(_selectedDevice!.serial);
      _isAppsFetched = true;
    } catch (_) {
    } finally {
      _isFetchingApps = false;
      _safeNotify();
    }
  }

  void _clearCachedApps() {
    _cachedApps = [];
    _isAppsFetched = false;
  }

  Future<List<String>> listDisplays() async {
    if (_selectedDevice == null) return [];
    return _service.listDisplays(_selectedDevice!.serial);
  }

  Future<List<String>> listCameras() async {
    if (_selectedDevice == null) return [];
    return _service.listCameras(_selectedDevice!.serial);
  }

  Future<ServiceResult<bool>> installApk(String apkPath) async {
    if (_selectedDevice == null) {
      return ServiceResult.fail(ServiceErrorCode.noDeviceSelected);
    }
    _isInstallingApk = true;
    _safeNotify();
    final result = await _service.installApk(_selectedDevice!.serial, apkPath);
    if (result.isSuccess) {
      _clearCachedApps();
    } else if (result.errorCode != null) {
      _setError(result.errorCode!, result.detail);
    }
    _isInstallingApk = false;
    _safeNotify();
    return result;
  }

  String buildCommandPreview() {
    if (_selectedDevice == null) return 'scrcpy (no device selected)';
    final args = ['-s', _selectedDevice!.serial, ..._config.buildArgs()];
    return 'scrcpy ${args.join(' ')}';
  }

  @override
  void dispose() {
    _disposed = true;
    _autoRefreshTimer?.cancel();
    _logSub?.cancel();
    _runSub?.cancel();
    _service.dispose();
    super.dispose();
  }
}
