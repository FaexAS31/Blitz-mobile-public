import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';

/// API environment configuration.
enum ApiEnvironment { local, production }

class ApiConstants {
  ApiConstants._();

  /// Your development machine's LAN IP (update if it changes)
  static const String _devMachineIp = '192.168.1.109';

  /// Production API base URL (HTTPS)
  static const String _productionBaseUrl = 'https://jesuslab135.com/api';

  /// Switch this to [ApiEnvironment.production] to target the public API.
  static const ApiEnvironment environment = ApiEnvironment.production;

  /// Resolved at startup by [init]. Defaults to LAN IP as safe fallback.
  static String baseUrl = 'http://$_devMachineIp:8000/api';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);

  /// Call once from main() before runApp().
  /// Sets [baseUrl] based on [environment] and device type.
  static Future<void> init() async {
    if (environment == ApiEnvironment.production) {
      baseUrl = _productionBaseUrl;
      return;
    }

    // Local environment: detect emulator vs physical device
    final bool isEmulator = await _isEmulator();

    if (isEmulator) {
      baseUrl = Platform.isAndroid
          ? 'http://10.0.2.2:8000/api'
          : 'http://localhost:8000/api';
    } else {
      baseUrl = 'http://$_devMachineIp:8000/api';
    }
  }

  static Future<bool> _isEmulator() async {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final info = await deviceInfo.androidInfo;
      return !info.isPhysicalDevice;
    } else if (Platform.isIOS) {
      final info = await deviceInfo.iosInfo;
      return !info.isPhysicalDevice;
    }
    return false;
  }
}
