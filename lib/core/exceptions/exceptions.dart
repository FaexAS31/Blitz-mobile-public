/// Exception handling utilities for the app.
///
/// Usage:
/// ```dart
/// import 'package:squadup/core/exceptions/exceptions.dart';
///
/// try {
///   await api.someCall();
/// } on NetworkException {
///   // Handle network error
/// } on AuthException catch (e) {
///   if (e.requiresReauth) {
///     // Force logout
///   }
/// } on ValidationException catch (e) {
///   // Show field errors
///   print(e.fieldErrors);
/// } on AppException catch (e) {
///   // Generic error handling
///   ErrorHandler.showError(context, e);
/// }
/// ```
export 'app_exceptions.dart';
export 'error_handler.dart';
