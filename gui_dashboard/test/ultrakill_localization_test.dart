import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations.dart';
import 'package:hwcontrol_dashboard/l10n/app_localizations_map.dart';
import 'package:hwcontrol_dashboard/services/localization_style_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ULTRAKILL ARB overlay only replaces known English keys', () async {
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
    expect(translated['dashboard'], 'CONTROL DECK');
    expect(translated['securityBlockedTitle'], canonical['securityBlockedTitle']);
  });


  test('Pirate overlay only replaces known English keys and preserves placeholders', () async {
    final catalog = jsonDecode(
      File('assets/l10n/variants/en_US/pirate.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(catalog['schemaVersion'], 1);
    expect(catalog['locale'], 'en-US');
    expect(catalog['style'], 'pirate');

    final messages = catalog['messages'] as Map<String, dynamic>;
    final canonical =
        lookupAppLocalizations(const Locale('en', 'US')).toStringMap();
    for (final entry in messages.entries) {
      expect(canonical.containsKey(entry.key), isTrue,
          reason: 'Unknown Pirate key: ${entry.key}');
      expect(entry.value, isA<String>());
      expect(
        HWControlLocalizationStyleService.placeholders(entry.value as String),
        HWControlLocalizationStyleService.placeholders(canonical[entry.key]!),
        reason: 'Placeholder mismatch for ${entry.key}',
      );
    }

    final translated = await HWControlLocalizationStyleService.applyStyle(
      localeCode: 'en-US',
      style: HWControlLocalizationStyleService.pirate,
      translations: canonical,
    );
    expect(translated['dashboard'], "Captain's Deck");
    expect(translated['securityBlockedTitle'], canonical['securityBlockedTitle']);
  });

  test('Windows shutdown terminal has one-second steps and three final lines', () {
    final script = File('assets/scripts/ultrakill_shutdown.bat')
        .readAsStringSync();
    expect(script, contains('timeout /t 1 /nobreak >nul'));
    expect(
      script.split("I DON'T WANT TO DIE.").length - 1,
      3,
    );
    expect(script, contains('SHUTDOWN COMPLETE'));
  });
}
