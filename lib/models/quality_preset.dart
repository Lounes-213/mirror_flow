import 'package:flutter/material.dart';
import 'scrcpy_config.dart';

/// Curated one-click mirroring presets for Simple Mode.
enum QualityPresetId { fast, balanced, ultra, gaming }

class QualityPreset {
  final QualityPresetId id;
  final IconData icon;
  final String videoCodec;
  final int maxSize;
  final int maxFps;
  final int videoBitRate;
  final int? displayBuffer;

  const QualityPreset({
    required this.id,
    required this.icon,
    required this.videoCodec,
    required this.maxSize,
    required this.maxFps,
    required this.videoBitRate,
    this.displayBuffer,
  });

  String get specBadge {
    final mbps = (videoBitRate / 1000000).round();
    return '${maxSize}p · ${maxFps}fps · ${mbps}M';
  }

  /// Applies only video-quality fields without wiping user audio/window prefs.
  ScrcpyConfig applyTo(ScrcpyConfig current) {
    return current.copyWith(
      videoCodec: videoCodec,
      maxSize: maxSize,
      maxFps: maxFps,
      videoBitRate: videoBitRate,
      displayBuffer: displayBuffer,
      clearFields: displayBuffer == null ? {'displayBuffer'} : null,
    );
  }

  static const List<QualityPreset> all = [
    QualityPreset(
      id: QualityPresetId.fast,
      icon: Icons.bolt_rounded,
      videoCodec: 'h264',
      maxSize: 800,
      maxFps: 30,
      videoBitRate: 2000000,
    ),
    QualityPreset(
      id: QualityPresetId.balanced,
      icon: Icons.balance_rounded,
      videoCodec: 'h264',
      maxSize: 1080,
      maxFps: 60,
      videoBitRate: 6000000,
    ),
    QualityPreset(
      id: QualityPresetId.ultra,
      icon: Icons.hd_rounded,
      videoCodec: 'h265',
      maxSize: 1920,
      maxFps: 60,
      videoBitRate: 14000000,
    ),
    QualityPreset(
      id: QualityPresetId.gaming,
      icon: Icons.sports_esports_rounded,
      videoCodec: 'h264',
      maxSize: 1280,
      maxFps: 120,
      videoBitRate: 12000000,
      displayBuffer: 0,
    ),
  ];

  static QualityPreset? detectFrom(ScrcpyConfig c) {
    for (final p in all) {
      if (c.videoCodec == p.videoCodec &&
          c.maxSize == p.maxSize &&
          c.maxFps == p.maxFps &&
          c.videoBitRate == p.videoBitRate) {
        return p;
      }
    }
    return null;
  }
}
