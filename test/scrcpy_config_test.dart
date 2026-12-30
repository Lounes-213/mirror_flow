import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_flow/models/quality_preset.dart';
import 'package:mirror_flow/models/scrcpy_config.dart';

void main() {
  group('ScrcpyConfig', () {
    test('defaults produce empty CLI args', () {
      final config = ScrcpyConfig();
      expect(config.buildArgs(), isEmpty);
      expect(config.getConfigEntries(), isEmpty);
    });

    test('JSON round-trip preserves key settings', () {
      final original = ScrcpyConfig(
        videoCodec: 'h265',
        maxSize: 1280,
        maxFps: 60,
        videoBitRate: 8000000,
        audioEnabled: false,
        turnScreenOff: true,
        fullscreen: true,
      );
      final restored = ScrcpyConfig.fromJson(original.toJson());
      expect(restored.videoCodec, 'h265');
      expect(restored.maxSize, 1280);
      expect(restored.maxFps, 60);
      expect(restored.videoBitRate, 8000000);
      expect(restored.audioEnabled, false);
      expect(restored.turnScreenOff, true);
      expect(restored.fullscreen, true);
    });

    test('recording generates mirror_flow_ default filename', () {
      final config = ScrcpyConfig(recording: true, recordFormat: 'mp4');
      final args = config.buildArgs();
      final idx = args.indexOf('-r');
      expect(idx, isNot(-1));
      expect(args[idx + 1], contains('mirror_flow_'));
      expect(args[idx + 1], endsWith('.mp4'));
    });

    test('resetSingleConfig reverts only requested field', () {
      final config = ScrcpyConfig(fullscreen: true, stayAwake: true);
      config.resetSingleConfig('fullscreen');
      expect(config.fullscreen, false);
      expect(config.stayAwake, true);
    });
  });

  group('QualityPreset', () {
    test('applyTo updates video fields without resetting audio/window', () {
      final base = ScrcpyConfig(audioEnabled: false, fullscreen: true);
      final balanced = QualityPreset.all.firstWhere(
        (p) => p.id == QualityPresetId.balanced,
      );
      final updated = balanced.applyTo(base);
      expect(updated.maxSize, 1080);
      expect(updated.maxFps, 60);
      expect(updated.audioEnabled, false);
      expect(updated.fullscreen, true);
      expect(QualityPreset.detectFrom(updated)?.id, QualityPresetId.balanced);
    });

    test('gaming preset sets zero display buffer', () {
      final gaming = QualityPreset.all.firstWhere(
        (p) => p.id == QualityPresetId.gaming,
      );
      final updated = gaming.applyTo(ScrcpyConfig());
      expect(updated.maxFps, 120);
      expect(updated.displayBuffer, 0);
    });
  });
}
