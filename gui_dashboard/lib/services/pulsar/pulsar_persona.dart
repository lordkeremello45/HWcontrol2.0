/// Original, factual status narration for the HWcontrol2.0 Pulsar companion.
///
/// These lines are spoken only when the user has explicitly enabled local
/// Piper speech and the ULTRAKILL style is active.
class HWControlPulsarPersona {
  HWControlPulsarPersona._();

  static const Map<String, String> _messages = <String, String>{
    'app.startup':
        'HWcontrol has started. I am Pulsar. Waiting for the local bridge.',
    'bridge.connected':
        'Local bridge connection established. Hardware telemetry can now be requested.',
    'bridge.disconnected':
        'Local bridge connection lost. Hardware commands are unavailable until the connection is restored.',
    'action.success':
        'The bridge acknowledged the command successfully.',
    'action.failed':
        'The command did not complete successfully. Review system status and hardware support.',
    'system.warning':
        'A system warning was detected. Review the live sensor readings and cooling status.',
    'diagnostics.completed':
        'The diagnostic sequence is complete. Review the report for details.',
  };

  static String? messageFor(String eventId) => _messages[eventId];
}
