/// Sanitizes an arbitrary error or exception into a safe, user-facing message
/// without leaking internal exception class names, Firebase codes, or stack traces.
String formatUserFacingError(
  Object? error, {
  String fallback =
      'कुछ त्रुटि हो गई। कृपया पुनः प्रयास करें। (Something went wrong. Please try again.)',
}) {
  if (error == null) return fallback;
  final raw = error.toString().trim();
  if (raw.isEmpty) return fallback;

  final lower = raw.toLowerCase();
  if (lower.contains('network') ||
      lower.contains('socketexception') ||
      lower.contains('unavailable') ||
      lower.contains('timeout') ||
      lower.contains('connection') ||
      lower.contains('offline')) {
    return 'इंटरनेट कनेक्शन उपलब्ध नहीं है। कृपया नेटवर्क जांचें और पुनः प्रयास करें। (Network unavailable. Please check your connection.)';
  }
  if (lower.contains('permission-denied') || lower.contains('unauthorized')) {
    return 'इस कार्य की अनुमति नहीं है। कृपया पुनः प्रयास करें। (Permission denied. Please try again.)';
  }
  if (error is Exception ||
      error is Error ||
      lower.contains('exception') ||
      lower.contains('error') ||
      lower.startsWith('bad state:') ||
      raw.contains('[') ||
      raw.contains('package:') ||
      raw.contains('dart:') ||
      raw.contains('\n')) {
    return fallback;
  }
  return raw;
}
