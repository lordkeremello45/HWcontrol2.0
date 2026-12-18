import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Launches the optional Windows-only ULTRAKILL shutdown terminal.
class HWControlShutdownSequenceService {
  HWControlShutdownSequenceService._();

  static const String _scriptAsset =
      'assets/scripts/ultrakill_shutdown.bat';

  static Future<void> launchWindowsSequence() async {
    if (!Platform.isWindows) return;

    final script = await rootBundle.loadString(_scriptAsset);
    final directory = await getTemporaryDirectory();
    final scriptFile = File(
      '${directory.path}${Platform.pathSeparator}hwcontrol_ultrakill_shutdown.bat',
    );
    await scriptFile.writeAsString(script, flush: true);

    // Detach the terminal so it remains visible after the dashboard exits.
    await Process.start(
      'cmd.exe',
      <String>['/c', 'start', '', scriptFile.path],
      mode: ProcessStartMode.detached,
      runInShell: false,
    );
  }
}
