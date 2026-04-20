import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';

/// Service for handling Stripe payment operations.
class PaymentService {
  PaymentService(this._apiClient);

  final ApiClient _apiClient;

  /// Create a Stripe Checkout session and open it in the browser.
  ///
  /// Returns the session ID if successful, or throws an error.
  Future<String> startCheckout({
    String successUrl = 'squadup://subscription/success',
    String cancelUrl = 'squadup://subscription/cancel',
  }) async {
    // Create checkout session via API
    final result = await _apiClient.createCheckoutSession(
      successUrl: successUrl,
      cancelUrl: cancelUrl,
    );

    // Open Stripe Checkout in browser
    final uri = Uri.parse(result.checkoutUrl);
    if (!await canLaunchUrl(uri)) {
      throw Exception('Could not launch checkout URL');
    }

    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    return result.sessionId;
  }

  /// Get the current subscription status.
  Future<SubscriptionStatusData> getSubscriptionStatus() async {
    return _apiClient.getSubscriptionStatus();
  }

  /// Cancel the current subscription.
  ///
  /// [immediate] - If true, cancel immediately. If false, cancel at period end.
  Future<void> cancelSubscription({bool immediate = false}) async {
    await _apiClient.cancelSubscription(immediate: immediate);
  }

  /// Reactivate a cancelled subscription (before period end).
  Future<void> reactivateSubscription() async {
    await _apiClient.reactivateSubscription();
  }
}
