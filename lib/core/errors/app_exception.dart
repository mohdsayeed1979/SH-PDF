/// Base class for all user-facing errors in SH PDF.
///
/// Screens should catch [AppException] and show [message] directly to the user.
/// Never surface a raw stack trace. Unexpected errors are wrapped by
/// [AppException.unexpected].
class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  /// Human-readable, safe to display to a normal user.
  final String message;

  /// Optional short machine code for logs / tests.
  final String? code;

  /// Original error, for logging only (never shown to users).
  final Object? cause;

  factory AppException.unexpected([Object? cause]) => AppException(
    "We couldn't complete this operation. Please try again.",
    code: 'unexpected',
    cause: cause,
  );

  @override
  String toString() => 'AppException(${code ?? '-'}): $message';
}

/// Thrown when a selected file is not a valid / readable document.
class InvalidFileException extends AppException {
  const InvalidFileException([
    super.message =
        'This file could not be processed. Please select a valid file.',
  ]) : super(code: 'invalid_file');
}

/// Thrown when a file format is not supported on the current platform.
class UnsupportedFormatException extends AppException {
  const UnsupportedFormatException([
    super.message = 'This file format is not supported on this platform.',
  ]) : super(code: 'unsupported_format');
}

/// Thrown when the correct password is required but missing / wrong.
class IncorrectPasswordException extends AppException {
  const IncorrectPasswordException([super.message = 'Incorrect password'])
    : super(code: 'incorrect_password');
}

/// Thrown when the user cancels a picker / operation. UI treats this as a
/// no-op (no error banner).
class OperationCancelledException extends AppException {
  const OperationCancelledException()
    : super('Operation cancelled', code: 'cancelled');
}

/// Thrown when a feature needs a backend / service that isn't configured yet.
class FeatureUnavailableException extends AppException {
  const FeatureUnavailableException([
    super.message = 'This feature is coming soon.',
  ]) : super(code: 'feature_unavailable');
}
