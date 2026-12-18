import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations_map.dart';
import 'package:hwcontrol_dashboard/services/localization_style_service.dart';
import 'package:hwcontrol_dashboard/services/pulsar/pulsar_persona.dart';
import 'package:hwcontrol_dashboard/services/theme/ultrakill_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ULTRAKILL bundled WAV assets are valid PCM files', () {
    const names = <String>[
      'startup',
      'select',
      'confirm',
      'error',
      'bridge_online',
      'bridge_offline',
    ];

    for (final name in names) {
      final path = 'assets/themes/ultrakill/audio/$name.wav.b64';
      final encoded = File(path).readAsStringSync().trim();
      final wav = base64Decode(encoded);
      final data = ByteData.sublistView(wav);

      expect(wav.length, greaterThan(44), reason: name);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF', reason: name);
      expect(ascii.decode(wav.sublist(8, 12)), 'WAVE', reason: name);
      expect(data.getUint32(4, Endian.little) + 8, wav.length, reason: name);
      expect(data.getUint16(20, Endian.little), 1, reason: '$name must be PCM');
      expect(data.getUint16(22, Endian.little), 1, reason: '$name must be mono');
      expect(data.getUint32(24, Endian.little), 22050, reason: name);
      expect(data.getUint16(34, Endian.little), 16, reason: name);
    }
  });

  test('ULTRAKILL theme keeps a monochrome interface and semantic error color', () {
    final theme = HWControlUltrakillTheme.build();

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, HWControlUltrakillTheme.background);
    expect(theme.colorScheme.primary, const Color(0xFFFFFFFF));
    expect(theme.colorScheme.error, HWControlUltrakillTheme.error);
    expect(theme.colorScheme.surface, HWControlUltrakillTheme.surface);
  });
  test('ULTRAKILL overlay is opt-in and protected strings remain canonical', () async {
    final english = lookupAppLocalizations(const Locale('en', 'US')).toStringMap();
    final ultrakill = await HWControlLocalizationStyleService.applyStyle(
      localeCode: 'en-US',
      style: HWControlLocalizationStyleService.ultrakill,
      translations: english,
    );
    final standard = await HWControlLocalizationStyleService.applyStyle(
      localeCode: 'en-US',
      style: HWControlLocalizationStyleService.standard,
      translations: english,
    );

    expect(ultrakill['dashboard'], 'MACHINE STATUS');
    expect(standard, english);
    expect(ultrakill['securityBlockedTitle'], english['securityBlockedTitle']);
    expect(ultrakill['updateStatusVerificationFailed'], english['updateStatusVerificationFailed']);
  });

  test('Pulsar only narrates known, factual system events', () {
    expect(HWControlPulsarPersona.messageFor('bridge.connected'), isNotNull);
    expect(HWControlPulsarPersona.messageFor('bridge.disconnected'), isNotNull);
    expect(HWControlPulsarPersona.messageFor('unverified.event'), isNull);
  });

}
