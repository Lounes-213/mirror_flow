import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import '../models/adb_device.dart';
import '../models/scrcpy_config.dart';
import '../models/service_result.dart';

/// Hardened, PC-safe controller for `scrcpy` and `adb`.
///
/// Safety guarantees:
/// - Invokes resolved executables directly (`runInShell: false`) to prevent
///   command injection and handle spaces/Unicode paths cleanly.
/// - Never kills unrelated processes (no `pkill -f scrcpy` or global `taskkill`).
/// - Only tracks and stops the child process started by this MirrorFlow instance.
/// - Enforces timeouts on helper commands so hung drivers never freeze the app.
/// - Decodes output with `allowMalformed: true` to survive non-UTF-8 locales.
class ScrcpyService {
  static const Utf8Decoder _safeUtf8 = Utf8Decoder(allowMalformed: true);
  static const String defaultQrServiceName = 'mirror-flow';

  String _scrcpyPath = '';
  String _adbPath = '';
  Process? _scrcpyProcess;
  bool _isStopping = false;

  final List<String> _logBuffer = [];
  final StreamController<String> _logController =
      StreamController<String>.broadcast();
  final StreamController<bool> _runningController =
      StreamController<bool>.broadcast();

  Stream<String> get logStream => _logController.stream;
  Stream<bool> get runningStream => _runningController.stream;
  List<String> get logs => List.unmodifiable(_logBuffer);
  bool get isRunning => _scrcpyProcess != null;
  bool get isScrcpyAvailable => _isExecutableResolvable(_scrcpyPath, 'scrcpy');
  bool get isAdbAvailable => _isExecutableResolvable(_adbPath, 'adb');

  String get scrcpyPath => _scrcpyPath;
  String get adbPath => _adbPath;

  // --- Static validators (unit-tested) ---

  static bool isValidIpv4(String input) {
    final trimmed = input.trim();
    final match = RegExp(r'^(?:\d{1,3}\.){3}\d{1,3}$').firstMatch(trimmed);
    if (match == null) return false;
    return trimmed.split('.').every((octet) {
      final value = int.tryParse(octet);
      return value != null && value >= 0 && value <= 255;
    });
  }

  static bool isValidPort(int? port) =>
      port != null && port >= 1 && port <= 65535;

  static bool isValidPairingCode(String code) =>
      RegExp(r'^\d{6}$').hasMatch(code.trim());

  static bool isValidApkFilePath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    if (!trimmed.toLowerCase().endsWith('.apk')) return false;
    return File(trimmed).existsSync();
  }

  static bool detectWaylandSession([Map<String, String>? env]) {
    if (!Platform.isLinux) return false;
    final map = env ?? Platform.environment;
    final sessionType = (map['XDG_SESSION_TYPE'] ?? '').toLowerCase();
    final waylandDisplay = map['WAYLAND_DISPLAY'] ?? '';
    return sessionType == 'wayland' || waylandDisplay.isNotEmpty;
  }

  static String buildQrPayload({
    required String pairingCode,
    String serviceName = defaultQrServiceName,
  }) {
    final safeName = serviceName.replaceAll(RegExp(r'[;:\r\n]'), '-');
    return 'WIFI:T:ADB;S:$safeName;P:${pairingCode.trim()};;';
  }

  // --- Path resolution & health ---

  bool _isExecutableResolvable(String configured, String fallbackName) {
    if (configured.isEmpty) return false;
    if (configured == fallbackName) return true;
    return File(configured).existsSync();
  }

  /// Accepts either a directory containing `scrcpy(.exe)` or the executable path.
  ServiceResult<String> setScrcpyPath(String rawPath) {
    final cleaned = rawPath.trim().replaceAll('"', '');
    if (cleaned.isEmpty) {
      return ServiceResult.fail(ServiceErrorCode.invalidPath);
    }

    final ext = Platform.isWindows ? '.exe' : '';
    final sep = Platform.pathSeparator;
    String? resolvedScrcpy;
    String? baseDir;

    final fileCandidate = File(cleaned);
    final dirCandidate = Directory(cleaned);

    if (fileCandidate.existsSync()) {
      final fileName = fileCandidate.uri.pathSegments.isNotEmpty
          ? fileCandidate.uri.pathSegments.last.toLowerCase()
          : '';
      if (fileName == 'scrcpy$ext'.toLowerCase()) {
        resolvedScrcpy = fileCandidate.path;
        baseDir = fileCandidate.parent.path;
      } else {
        return ServiceResult.fail(
          ServiceErrorCode.invalidPath,
          'Expected scrcpy$ext',
        );
      }
    } else if (dirCandidate.existsSync()) {
      final exeInDir = File('$cleaned${sep}scrcpy$ext');
      if (exeInDir.existsSync()) {
        resolvedScrcpy = exeInDir.path;
        baseDir = cleaned;
      } else {
        return ServiceResult.fail(
          ServiceErrorCode.invalidPath,
          'scrcpy$ext not found in folder',
        );
      }
    } else {
      return ServiceResult.fail(
        ServiceErrorCode.invalidPath,
        'Path does not exist',
      );
    }

    _scrcpyPath = resolvedScrcpy;

    final adbInDir = File('$baseDir${sep}adb$ext');
    if (adbInDir.existsSync()) {
      _adbPath = adbInDir.path;
    } else {
      final sdkAdb = _findAndroidSdkAdb();
      if (sdkAdb != null) {
        _adbPath = sdkAdb;
      }
    }

    return ServiceResult.ok(_scrcpyPath);
  }

  String? _findAndroidSdkAdb() {
    final ext = Platform.isWindows ? '.exe' : '';
    final sep = Platform.pathSeparator;
    final candidates = <String>[
      if (Platform.environment['ANDROID_HOME'] != null)
        '${Platform.environment['ANDROID_HOME']}${sep}platform-tools${sep}adb$ext',
      if (Platform.environment['ANDROID_SDK_ROOT'] != null)
        '${Platform.environment['ANDROID_SDK_ROOT']}${sep}platform-tools${sep}adb$ext',
      if (Platform.isWindows && Platform.environment['LOCALAPPDATA'] != null)
        '${Platform.environment['LOCALAPPDATA']}${sep}Android${sep}Sdk${sep}platform-tools${sep}adb.exe',
    ];
    for (final path in candidates) {
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  Future<String?> _findOnSystemPath(String tool) async {
    try {
      final lookup = Platform.isWindows ? 'where' : 'which';
      final result = await _runWithTimeout(
        lookup,
        [tool],
        timeout: const Duration(seconds: 5),
      );
      if (result != null && result.exitCode == 0) {
        final first = result.stdout
            .replaceAll('\r\n', '\n')
            .split('\n')
            .map((l) => l.trim())
            .firstWhere((l) => l.isNotEmpty, orElse: () => '');
        if (first.isNotEmpty && File(first).existsSync()) {
          return first;
        }
      }
    } catch (e) {
      _addLog('PATH lookup skipped for $tool: $e');
    }
    return null;
  }

  /// Candidate folders bundled directly alongside the running MirrorFlow binary.
  List<String> _bundledToolDirs() {
    final sep = Platform.pathSeparator;
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final parentDir = Directory(exeDir).parent.path;
    return <String>[
      '$exeDir${sep}scrcpy',
      exeDir,
      '$exeDir${sep}tools${sep}windows${sep}scrcpy',
      '$exeDir${sep}data${sep}scrcpy',
      if (Platform.isMacOS) '$parentDir${sep}Resources${sep}scrcpy',
      if (Platform.isLinux) '$exeDir${sep}tools${sep}linux${sep}scrcpy',
      '${Directory.current.path}${sep}tools${sep}windows${sep}scrcpy',
    ];
  }

  Future<bool> autoDetect() async {
    final ext = Platform.isWindows ? '.exe' : '';
    final sep = Platform.pathSeparator;

    // 1. Always prefer scrcpy + adb bundled directly inside MirrorFlow.
    for (final dir in _bundledToolDirs()) {
      final candidate = '$dir${sep}scrcpy$ext';
      if (File(candidate).existsSync()) {
        if (setScrcpyPath(dir).isSuccess) {
          _addLog('Using bundled scrcpy from: $dir');
          if (!isAdbAvailable) {
            final adbOnPath = await _findOnSystemPath('adb');
            if (adbOnPath != null) _adbPath = adbOnPath;
          }
          return true;
        }
      }
    }

    // 2. Fallback to system PATH.
    final scrcpyOnPath = await _findOnSystemPath('scrcpy');
    if (scrcpyOnPath != null) {
      final res = setScrcpyPath(scrcpyOnPath);
      if (res.isSuccess) {
        if (!isAdbAvailable) {
          final adbOnPath = await _findOnSystemPath('adb');
          if (adbOnPath != null) _adbPath = adbOnPath;
        }
        return true;
      }
    }

    final commonDirs = Platform.isWindows
        ? <String>[
            if (Platform.environment['USERPROFILE'] != null)
              '${Platform.environment['USERPROFILE']}${sep}scrcpy',
            if (Platform.environment['LOCALAPPDATA'] != null)
              '${Platform.environment['LOCALAPPDATA']}${sep}scrcpy',
            'C:${sep}scrcpy',
            if (Platform.environment['ProgramFiles'] != null)
              '${Platform.environment['ProgramFiles']}${sep}scrcpy',
            if (Platform.environment['USERPROFILE'] != null)
              '${Platform.environment['USERPROFILE']}${sep}scoop${sep}apps${sep}scrcpy${sep}current',
          ]
        : <String>[
            '/opt/homebrew/bin',
            '/usr/local/bin',
            '/usr/bin',
            '/snap/bin',
          ];

    for (final dir in commonDirs) {
      final candidate = '$dir${sep}scrcpy$ext';
      if (File(candidate).existsSync()) {
        if (setScrcpyPath(dir).isSuccess) {
          if (!isAdbAvailable) {
            final adbOnPath = await _findOnSystemPath('adb');
            if (adbOnPath != null) _adbPath = adbOnPath;
          }
          return true;
        }
      }
    }

    // Even if scrcpy is missing, detect adb so health UI is accurate.
    if (!isAdbAvailable) {
      final adb = _findAndroidSdkAdb() ?? await _findOnSystemPath('adb');
      if (adb != null) _adbPath = adb;
    }

    return false;
  }

  Future<EnvironmentHealth> runHealthCheck() async {
    if (!isScrcpyAvailable) {
      await autoDetect();
    } else if (!isAdbAvailable) {
      final adb = _findAndroidSdkAdb() ?? await _findOnSystemPath('adb');
      if (adb != null) _adbPath = adb;
    }

    final version = isScrcpyAvailable ? await getVersion() : null;
    return EnvironmentHealth(
      scrcpyFound: isScrcpyAvailable,
      adbFound: isAdbAvailable,
      scrcpyPath: _scrcpyPath,
      adbPath: _adbPath,
      scrcpyVersion: version,
      isWaylandSession: detectWaylandSession(),
    );
  }

  Future<String?> getVersion() async {
    if (_scrcpyPath.isEmpty) return null;
    final res = await _runWithTimeout(
      _scrcpyPath,
      ['--version'],
      timeout: const Duration(seconds: 6),
    );
    if (res != null && res.exitCode == 0) {
      final first = res.stdout.replaceAll('\r\n', '\n').split('\n').first.trim();
      return first.isEmpty ? null : first;
    }
    return null;
  }

  // --- Safe subprocess runner with timeout ---

  Future<_CmdOutput?> _runWithTimeout(
    String executable,
    List<String> args, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    Process? proc;
    try {
      proc = await Process.start(executable, args, runInShell: false);
      final stdoutFuture = proc.stdout.transform(_safeUtf8).join();
      final stderrFuture = proc.stderr.transform(_safeUtf8).join();

      final exitCode = await proc.exitCode.timeout(timeout);
      final stdout = await stdoutFuture;
      final stderr = await stderrFuture;
      return _CmdOutput(exitCode: exitCode, stdout: stdout, stderr: stderr);
    } on TimeoutException {
      _addLog('[ERR] Command timed out: $executable ${args.join(' ')}');
      if (proc != null) {
        await _terminateProcessTree(proc);
      }
      return null;
    } catch (e) {
      _addLog('[ERR] Failed to run $executable: $e');
      return null;
    }
  }

  Future<void> _terminateProcessTree(Process process) async {
    final pid = process.pid;
    try {
      process.kill(ProcessSignal.sigterm);
    } catch (_) {}

    try {
      await process.exitCode.timeout(
        const Duration(seconds: 2),
        onTimeout: () async {
          if (Platform.isWindows) {
            // Only targets our own child PID tree (/PID), never unrelated processes.
            try {
              await Process.run(
                'taskkill',
                ['/T', '/F', '/PID', '$pid'],
                runInShell: false,
              );
            } catch (_) {}
          } else {
            try {
              process.kill(ProcessSignal.sigkill);
            } catch (_) {}
          }
          return -1;
        },
      );
    } catch (_) {}
  }

  String _effectiveAdb() => _adbPath;

  // --- Device management ---

  Future<List<AdbDevice>> listDevices() async {
    if (!isAdbAvailable) return [];
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['devices', '-l'],
      timeout: const Duration(seconds: 8),
    );
    if (result == null || result.exitCode != 0) return [];

    final lines = result.stdout.replaceAll('\r\n', '\n').split('\n');
    final devices = <AdbDevice>[];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty ||
          trimmed.startsWith('List of') ||
          trimmed.startsWith('*')) {
        continue;
      }

      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;

      final serial = parts[0];
      final state = parts[1];
      String? model;
      String? product;
      String? transportId;

      for (final part in parts.skip(2)) {
        if (part.startsWith('model:')) {
          model = part.substring(6);
        } else if (part.startsWith('product:')) {
          product = part.substring(8);
        } else if (part.startsWith('transport_id:')) {
          transportId = part.substring(13);
        }
      }

      devices.add(
        AdbDevice(
          serial: serial,
          state: state,
          model: model,
          product: product,
          transportId: transportId,
        ),
      );
    }
    return devices;
  }

  Future<ServiceResult<bool>> connectWifi(String ip, {int port = 5555}) async {
    if (!isAdbAvailable) return ServiceResult.fail(ServiceErrorCode.adbNotFound);
    if (!isValidIpv4(ip)) return ServiceResult.fail(ServiceErrorCode.invalidIp);
    if (!isValidPort(port)) {
      return ServiceResult.fail(ServiceErrorCode.invalidPort);
    }

    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['connect', '${ip.trim()}:$port'],
      timeout: const Duration(seconds: 12),
    );
    if (result == null) return ServiceResult.fail(ServiceErrorCode.timeout);

    final output = result.stdout.trim();
    if (output.isNotEmpty) _addLog('ADB Connect: $output');
    if (result.stderr.trim().isNotEmpty) _addLog('[ERR] ${result.stderr.trim()}');

    if (output.toLowerCase().contains('connected to') ||
        output.toLowerCase().contains('already connected')) {
      return ServiceResult.ok(true);
    }
    return ServiceResult.fail(ServiceErrorCode.connectFailed, output);
  }

  Future<bool> tcpipMode(String serial, {int port = 5555}) async {
    if (!isAdbAvailable || !isValidPort(port)) return false;
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['-s', serial, 'tcpip', '$port'],
      timeout: const Duration(seconds: 10),
    );
    if (result == null) return false;
    if (result.stdout.trim().isNotEmpty) {
      _addLog('TCPIP Mode: ${result.stdout.trim()}');
    }
    return result.exitCode == 0;
  }

  Future<void> disconnectWifi(String address) async {
    if (!isAdbAvailable) return;
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['disconnect', address],
      timeout: const Duration(seconds: 8),
    );
    if (result != null && result.stdout.trim().isNotEmpty) {
      _addLog('ADB Disconnect: ${result.stdout.trim()}');
    }
  }

  Future<ServiceResult<bool>> pairDevice(
    String ip,
    int port,
    String code,
  ) async {
    if (!isAdbAvailable) return ServiceResult.fail(ServiceErrorCode.adbNotFound);
    if (!isValidIpv4(ip)) return ServiceResult.fail(ServiceErrorCode.invalidIp);
    if (!isValidPort(port)) {
      return ServiceResult.fail(ServiceErrorCode.invalidPort);
    }
    if (!isValidPairingCode(code)) {
      return ServiceResult.fail(ServiceErrorCode.invalidPairingCode);
    }

    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['pair', '${ip.trim()}:$port', code.trim()],
      timeout: const Duration(seconds: 15),
    );
    if (result == null) return ServiceResult.fail(ServiceErrorCode.timeout);

    final output = result.stdout.trim();
    _addLog('ADB Pair: $output');
    if (output.contains('Successfully paired')) {
      return ServiceResult.ok(true);
    }
    return ServiceResult.fail(ServiceErrorCode.pairingFailed, output);
  }

  String buildWirelessDebugQrPayload({
    required String pairingCode,
    String serviceName = defaultQrServiceName,
  }) => buildQrPayload(pairingCode: pairingCode, serviceName: serviceName);

  Future<ServiceResult<bool>> connectWithQrPairing({
    required String pairingCode,
    String serviceName = defaultQrServiceName,
    Duration timeout = const Duration(seconds: 35),
  }) async {
    if (!isAdbAvailable) return ServiceResult.fail(ServiceErrorCode.adbNotFound);
    if (!isValidPairingCode(pairingCode)) {
      return ServiceResult.fail(ServiceErrorCode.invalidPairingCode);
    }

    _addLog('Wireless QR: waiting for pairing service...');
    final pairingTarget = await _waitForMdnsService(
      serviceType: '_adb-tls-pairing._tcp',
      timeout: timeout,
      preferredServiceName: serviceName,
    );

    if (pairingTarget == null) {
      _addLog('Wireless QR: no pairing service discovered in time.');
      return ServiceResult.fail(ServiceErrorCode.timeout);
    }

    final paired = await pairDevice(
      pairingTarget.ip,
      pairingTarget.port,
      pairingCode,
    );
    if (!paired.isSuccess) return paired;

    _addLog('Wireless QR: paired. Waiting for connect service...');
    final connectTarget = await _waitForMdnsService(
      serviceType: '_adb-tls-connect._tcp',
      timeout: const Duration(seconds: 12),
      preferredAddress: pairingTarget.ip,
      preferredServiceName: serviceName,
    );

    if (connectTarget == null) {
      _addLog('Wireless QR: no connect service discovered after pairing.');
      return ServiceResult.fail(ServiceErrorCode.connectFailed);
    }

    return connectWifi(connectTarget.ip, port: connectTarget.port);
  }

  Future<_AdbMdnsService?> _waitForMdnsService({
    required String serviceType,
    required Duration timeout,
    String? preferredAddress,
    String? preferredServiceName,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final services = await _listMdnsServices();
      final candidates = services.where((s) => s.type == serviceType).toList();
      if (candidates.isNotEmpty) {
        var picked = candidates.first;
        if (preferredAddress != null) {
          final byAddress = candidates.where((c) => c.ip == preferredAddress);
          if (byAddress.isNotEmpty) picked = byAddress.first;
        }
        if (preferredServiceName != null && preferredServiceName.isNotEmpty) {
          final needle = preferredServiceName.toLowerCase();
          final byName = candidates.where(
            (c) => c.name.toLowerCase().contains(needle),
          );
          if (byName.isNotEmpty) picked = byName.first;
        }
        return picked;
      }
      await Future.delayed(const Duration(milliseconds: 1200));
    }
    return null;
  }

  Future<List<_AdbMdnsService>> _listMdnsServices() async {
    if (!isAdbAvailable) return [];
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['mdns', 'services'],
      timeout: const Duration(seconds: 6),
    );
    if (result == null || result.exitCode != 0) return [];

    final lines = result.stdout.replaceAll('\r\n', '\n').split('\n');
    final services = <_AdbMdnsService>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('List of') || line.startsWith('*')) {
        continue;
      }

      final type = line.contains('_adb-tls-pairing._tcp')
          ? '_adb-tls-pairing._tcp'
          : line.contains('_adb-tls-connect._tcp')
          ? '_adb-tls-connect._tcp'
          : null;
      if (type == null) continue;

      final ipPort = RegExp(r'(\d+\.\d+\.\d+\.\d+):(\d+)').firstMatch(line);
      if (ipPort == null) continue;

      final ip = ipPort.group(1)!;
      final port = int.tryParse(ipPort.group(2)!);
      if (port == null || !isValidPort(port)) continue;

      final name = line.split(RegExp(r'\s+')).first;
      services.add(_AdbMdnsService(name: name, type: type, ip: ip, port: port));
    }

    return services;
  }

  // --- Device inspection ---

  Future<List<String>> _runScrcpyList(String serial, String flag) async {
    if (!isScrcpyAvailable) return [];
    final result = await _runWithTimeout(
      _scrcpyPath,
      ['-s', serial, flag],
      timeout: const Duration(seconds: 12),
    );
    if (result == null || result.exitCode != 0) return [];
    return result.stdout
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('['))
        .toList();
  }

  Future<List<String>> listApps(String serial) =>
      _runScrcpyList(serial, '--list-apps');

  Future<List<String>> listDisplays(String serial) =>
      _runScrcpyList(serial, '--list-displays');

  Future<List<String>> listCameras(String serial) =>
      _runScrcpyList(serial, '--list-cameras');

  // --- Mirroring lifecycle (only manages OUR child process) ---

  Future<ServiceResult<bool>> start(String serial, ScrcpyConfig config) async {
    if (!isScrcpyAvailable) {
      return ServiceResult.fail(ServiceErrorCode.scrcpyNotFound);
    }

    if (_scrcpyProcess != null) {
      _addLog('Stopping previous MirrorFlow session...');
      await stop();
    }

    // Ensure recording destination directory exists if recording is enabled.
    final args = ['-s', serial, ...config.buildArgs()];
    _addLog('> $_scrcpyPath ${args.join(' ')}');

    try {
      final process = await Process.start(
        _scrcpyPath,
        args,
        runInShell: false,
      );
      _scrcpyProcess = process;
      if (!_runningController.isClosed) _runningController.add(true);

      process.stdout.transform(_safeUtf8).transform(const LineSplitter()).listen(
        _addLog,
        onError: (_) {},
      );

      process.stderr.transform(_safeUtf8).transform(const LineSplitter()).listen(
        (line) => _addLog('[ERR] $line'),
        onError: (_) {},
      );

      process.exitCode.then((code) {
        _addLog('scrcpy exited with code $code');
        if (identical(_scrcpyProcess, process)) {
          _scrcpyProcess = null;
          if (!_runningController.isClosed) _runningController.add(false);
        }
      });

      return ServiceResult.ok(true);
    } catch (e) {
      _addLog('[ERR] Failed to start scrcpy: $e');
      _scrcpyProcess = null;
      if (!_runningController.isClosed) _runningController.add(false);
      return ServiceResult.fail(ServiceErrorCode.processFailed, e.toString());
    }
  }

  Future<void> stop() async {
    if (_isStopping) return;
    final process = _scrcpyProcess;
    if (process == null) return;

    _isStopping = true;
    _scrcpyProcess = null;
    if (!_runningController.isClosed) _runningController.add(false);
    _addLog('Stopping scrcpy...');

    try {
      await _terminateProcessTree(process);
      _addLog('scrcpy stopped.');
    } finally {
      _isStopping = false;
    }
  }

  Future<ServiceResult<bool>> installApk(String serial, String apkPath) async {
    if (!isAdbAvailable) return ServiceResult.fail(ServiceErrorCode.adbNotFound);
    if (!isValidApkFilePath(apkPath)) {
      return ServiceResult.fail(ServiceErrorCode.invalidApk);
    }

    _addLog('> adb -s $serial install -r "$apkPath"');
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['-s', serial, 'install', '-r', apkPath],
      timeout: const Duration(seconds: 120),
    );
    if (result == null) return ServiceResult.fail(ServiceErrorCode.timeout);

    final output = result.stdout.trim();
    final error = result.stderr.trim();
    if (output.isNotEmpty) _addLog(output);
    if (error.isNotEmpty) _addLog('[ERR] $error');

    if (result.exitCode == 0 && output.contains('Success')) {
      return ServiceResult.ok(true);
    }
    return ServiceResult.fail(
      ServiceErrorCode.installFailed,
      error.isNotEmpty ? error : output,
    );
  }

  Future<String?> getDeviceIp(String serial) async {
    if (!isAdbAvailable) return null;
    final result = await _runWithTimeout(
      _effectiveAdb(),
      ['-s', serial, 'shell', 'ip', 'route'],
      timeout: const Duration(seconds: 6),
    );
    if (result != null && result.exitCode == 0) {
      final match = RegExp(r'src (\d+\.\d+\.\d+\.\d+)').firstMatch(result.stdout);
      if (match != null) return match.group(1);
    }
    return null;
  }

  void _addLog(String msg) {
    if (_logController.isClosed) return;
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    final entry = '[$timestamp] $msg';
    _logBuffer.add(entry);
    if (_logBuffer.length > 1000) {
      _logBuffer.removeRange(0, _logBuffer.length - 1000);
    }
    _logController.add(entry);
    if (kDebugMode) {
      debugPrint(entry);
    }
  }

  void clearLogs() {
    _logBuffer.clear();
  }

  void dispose() {
    stop().whenComplete(() {
      if (!_logController.isClosed) _logController.close();
      if (!_runningController.isClosed) _runningController.close();
    });
  }
}

class _CmdOutput {
  final int exitCode;
  final String stdout;
  final String stderr;

  const _CmdOutput({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });
}

class _AdbMdnsService {
  final String name;
  final String type;
  final String ip;
  final int port;

  const _AdbMdnsService({
    required this.name,
    required this.type,
    required this.ip,
    required this.port,
  });
}
