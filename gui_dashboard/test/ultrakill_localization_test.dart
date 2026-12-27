import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations_map.dart';
import 'package:hwcontrol_dashboard/services/localization_style_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ULTRAKILL overlay only replaces known English keys and preserves placeholders', () async {
    final catalog = jsonDecode(
      File('assets/l10n/variants/en_US/ultrakill.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(catalog['@@locale'], 'en_US');

    final canonical =
        lookupAppLocalizations(const Locale('en', 'US')).toStringMap();
    for (final entry in catalog.entries) {
      if (entry.key.startsWith('@')) continue;
      expect(canonical.containsKey(entry.key), isTrue,
          reason: 'Unknown ULTRAKILL key: ${entry.key}');
      expect(entry.value, isA<String>());
      expect(
        HWControlLocalizationStyleService.placeholders(entry.value as String),
        HWControlLocalizationStyleService.placeholders(canonical[entry.key]!),
        reason: 'Placeholder mismatch for ${entry.key}',
      );
    }

    final translated = await HWControlLocalizationStyleService.applyStyle(
      localeCode: 'en-US',
      style: HWControlLocalizationStyleService.ultrakill,
      translations: canonical,
    );
    expect(translated['dashboard'], 'MACHINE STATUS');
    expect(translated['securityBlockedTitle'], canonical['securityBlockedTitle']);
  });
}
