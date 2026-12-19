import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Activates Firebase App Check before any Firebase AI call.
///
/// Debug providers are used only when [kDebugMode] is true.
/// Release/profile builds use Play Integrity (Android) and App Attest with
/// DeviceCheck fallback (iOS). Failures are logged and never crash the app.
class AiBootstrap {
  AiBootstrap._();

  static bool _initialized = false;
  static bool _appCheckReady = false;

  static bool get isAppCheckReady => _appCheckReady;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    final androidProviderName = kDebugMode
        ? 'AndroidDebugProvider'
        : 'AndroidPlayIntegrityProvider';

    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
        providerApple: kDebugMode
            ? const AppleDebugProvider()
            : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      );
      _appCheckReady = true;
      if (defaultTargetPlatform == TargetPlatform.android) {
        debugPrint(
          'AiBootstrap: App Check activated with $androidProviderName '
          '(debug=$kDebugMode)',
        );
      } else {
        debugPrint('AiBootstrap: App Check activated (debug=$kDebugMode)');
      }
    } catch (e, st) {
      _appCheckReady = false;
      debugPrint('AiBootstrap: App Check activate failed: $e\n$st');
    }
  }
}
