import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/biometric_service.dart';

/// Provider for the biometric service singleton.
final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});

/// Provider to check if biometrics are available on this device.
final biometricAvailableProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(biometricServiceProvider);
  return service.isBiometricAvailable();
});

/// Provider to check if biometric auth is enabled by user.
final biometricEnabledProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(biometricServiceProvider);
  return service.isBiometricEnabled();
});

/// Provider to get the biometric type name (Face ID / Touch ID).
final biometricTypeNameProvider = FutureProvider<String>((ref) async {
  final service = ref.watch(biometricServiceProvider);
  return service.getBiometricTypeName();
});

/// Notifier to manage biometric lock state.
class BiometricLockNotifier extends StateNotifier<bool> {
  BiometricLockNotifier() : super(true); // Start locked

  void unlock() => state = false;
  void lock() => state = true;
}

/// Provider for biometric lock state.
/// true = locked (needs authentication)
/// false = unlocked (authenticated)
final biometricLockProvider =
    StateNotifierProvider<BiometricLockNotifier, bool>((ref) {
  return BiometricLockNotifier();
});
