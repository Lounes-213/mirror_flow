import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_flow/core/app_localizations.dart';
import 'package:mirror_flow/models/quality_preset.dart';
import 'package:mirror_flow/models/service_result.dart';

void main() {
  test('English and Arabic localizations provide non-empty strings & direction', () {
    const en = AppStrings(Locale('en'));
    const ar = AppStrings(Locale('ar'));

    expect(en.direction, TextDirection.ltr);
    expect(ar.direction, TextDirection.rtl);

    for (final s in [en, ar]) {
      expect(s.appName, 'MirrorFlow');
      expect(s.startMirroring, isNotEmpty);
      expect(s.stopMirroring, isNotEmpty);
      expect(s.noDevicesTitle, isNotEmpty);
      expect(s.safetyNoteBody, isNotEmpty);
      for (final preset in QualityPresetId.values) {
        expect(s.presetTitle(preset), isNotEmpty);
        expect(s.presetSubtitle(preset), isNotEmpty);
      }
      for (final code in ServiceErrorCode.values) {
        expect(s.errorMessage(code), isNotEmpty);
      }
    }
  });
}
