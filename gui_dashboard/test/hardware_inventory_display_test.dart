import 'package:flutter_test/flutter_test.dart';
import 'package:hwcontrol_dashboard/services/hardware_inventory_display.dart';

void main() {
  group('hardwareInventoryStatusIsPresent', () {
    test('treats partial and limited detection as present', () {
      expect(hardwareInventoryStatusIsPresent('partial'), isTrue);
      expect(hardwareInventoryStatusIsPresent('limited'), isTrue);
      expect(hardwareInventoryStatusIsPresent('incomplete'), isTrue);
      expect(hardwareInventoryStatusIsPresent('stale'), isTrue);
      expect(hardwareInventoryStatusIsPresent('partially_available'), isTrue);
      expect(hardwareInventoryStatusIsPresent('limited_support'), isTrue);
    });

    test('keeps unavailable capabilities unavailable without a device', () {
      expect(hardwareInventoryStatusIsPresent('unavailable'), isFalse);
      expect(hardwareInventoryStatusIsPresent('unsupported'), isFalse);
    });

    test('keeps a discovered device present when a capability is unavailable', () {
      expect(
        hardwareInventoryStatusIsPresent(
          'unsupported',
          hasDiscoveredDevice: true,
        ),
        isTrue,
      );
    });

    test('treats permission-denied hardware as physically present', () {
      expect(hardwareInventoryStatusIsPresent('permission_denied'), isTrue);
    });
  });

  group('hardwarePresenceLabel', () {
    test('localizes the present state for Turkish and English', () {
      expect(hardwarePresenceLabel('tr', true), 'Var');
      expect(hardwarePresenceLabel('en', true), 'Present');
      expect(hardwarePresenceLabel('tr', false), 'Yok');
    });
  });
}
