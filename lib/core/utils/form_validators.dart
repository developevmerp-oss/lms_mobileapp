/// Centralized form field validators used across all screens.
class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredField(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email address is required';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? emailOrPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email or mobile number is required';
    if (trimmed.contains('@')) {
      if (!_emailRegex.hasMatch(trimmed)) {
        return 'Enter a valid email address';
      }
      return null;
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid email or 10-digit mobile number';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Password is required';
    if (raw.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  static String? optionalPassword(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) return null;
    if (raw.trim().length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Please confirm your password';
    if (raw != originalPassword) return 'Passwords do not match';
    return null;
  }

  static String? optionalPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (RegExp(r'[^0-9+\-\s()]').hasMatch(trimmed)) {
      return 'Enter a valid phone number';
    }
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid 10–15 digit phone number';
    }
    return null;
  }

  static String? positiveNumber(
    String? value, {
    String fieldName = 'Amount',
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required' : null;
    }
    final num? parsed = num.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid positive $fieldName';
    }
    return null;
  }

  static String? url(
    String? value, {
    String fieldName = 'URL',
    bool required = false,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? '$fieldName is required' : null;
    }
    final uri = Uri.tryParse(trimmed);
    final isValid = uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    if (!isValid) {
      return 'Enter a valid http:// or https:// link';
    }
    return null;
  }
}
