/// Presentation helpers for normalized hardware inventory status values.
///
/// Presence and capability are different concepts: a device can be present
/// even when only part of its telemetry or control surface is available.
bool hardwareInventoryStatusIsPresent(
  String? rawStatus, {
  bool hasDiscoveredDevice = false,
}) {
  final status = (rawStatus ?? '').trim().toLowerCase().replaceAll('-', '_');

  const presentStatuses = <String>{
    'ok',
    'partial',
    'limited',
    'incomplete',
    'degraded',
    'detected',
    'available',
    'present',
    'permission_denied',
    'stale',
  };

  if (presentStatuses.contains(status) ||
      status.contains('partial') ||
      status.contains('limited') ||
      status.contains('incomplete') ||
      status.contains('degraded') ||
      status.contains('stale')) {
    return true;
  }

  // Explicitly unavailable/unsupported means the capability is not usable,
  // but a separately discovered device still remains physically present.
  return hasDiscoveredDevice;
}

String hardwarePresenceLabel(String? languageCode, bool present) {
  switch ((languageCode ?? '').toLowerCase()) {
    case 'tr':
      return present ? 'Var' : 'Yok';
    case 'de':
      return present ? 'Vorhanden' : 'Nicht erkannt';
    case 'fr':
      return present ? 'Présent' : 'Non détecté';
    case 'it':
      return present ? 'Presente' : 'Non rilevato';
    case 'ja':
      return present ? '検出済み' : '未検出';
    default:
      return present ? 'Present' : 'Not detected';
  }
}
