import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_flow/services/scrcpy_service.dart';

void main() {
  group('ScrcpyService validators', () {
    test('isValidIpv4 accepts valid IPv4 and rejects invalid', () {
      expect(ScrcpyService.isValidIpv4('192.168.1.24'), true);
      expect(ScrcpyService.isValidIpv4('10.0.0.1'), true);
      expect(ScrcpyService.isValidIpv4(' 127.0.0.1 '), true);
      expect(ScrcpyService.isValidIpv4('256.1.1.1'), false);
      expect(ScrcpyService.isValidIpv4('192.168.1'), false);
      expect(ScrcpyService.isValidIpv4('192.168.1.1; rm -rf /'), false);
    });

    test('isValidPort enforces 1..65535', () {
      expect(ScrcpyService.isValidPort(1), true);
      expect(ScrcpyService.isValidPort(5555), true);
      expect(ScrcpyService.isValidPort(65535), true);
      expect(ScrcpyService.isValidPort(0), false);
      expect(ScrcpyService.isValidPort(-1), false);
      expect(ScrcpyService.isValidPort(65536), false);
      expect(ScrcpyService.isValidPort(null), false);
    });

    test('isValidPairingCode enforces exactly 6 digits', () {
      expect(ScrcpyService.isValidPairingCode('123456'), true);
      expect(ScrcpyService.isValidPairingCode('000001'), true);
      expect(ScrcpyService.isValidPairingCode('12345'), false);
      expect(ScrcpyService.isValidPairingCode('1234567'), false);
      expect(ScrcpyService.isValidPairingCode('12ab56'), false);
    });

    test('buildQrPayload sanitizes service name delimiters', () {
      final payload = ScrcpyService.buildQrPayload(
        pairingCode: '482910',
        serviceName: 'mirror;flow:test',
      );
      expect(payload, 'WIFI:T:ADB;S:mirror-flow-test;P:482910;;');
    });

    test('setScrcpyPath rejects nonexistent or empty path safely', () {
      final service = ScrcpyService();
      expect(service.setScrcpyPath('').isSuccess, false);
      expect(service.setScrcpyPath('Z:\\definitely_missing_12345').isSuccess, false);
    });
  });
}
