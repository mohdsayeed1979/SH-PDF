import 'dart:typed_data';

/// Lifecycle of a long-running file operation, per spec §33.
enum ProcessingStage { idle, selecting, processing, success, failed, cancelled }

/// Immutable snapshot of an operation's progress, surfaced to the UI.
class ProcessingSnapshot {
  const ProcessingSnapshot({
    this.stage = ProcessingStage.idle,
    this.progress,
    this.message,
    this.error,
  });

  final ProcessingStage stage;

  /// 0.0–1.0 when known, `null` for indeterminate work.
  final double? progress;

  /// Short status line, e.g. `Processing page 3 of 12…`.
  final String? message;

  /// User-safe error message when [stage] is [ProcessingStage.failed].
  final String? error;

  bool get isBusy =>
      stage == ProcessingStage.processing || stage == ProcessingStage.selecting;

  ProcessingSnapshot copyWith({
    ProcessingStage? stage,
    double? progress,
    String? message,
    String? error,
  }) => ProcessingSnapshot(
    stage: stage ?? this.stage,
    progress: progress ?? this.progress,
    message: message ?? this.message,
    error: error ?? this.error,
  );

  static const idle = ProcessingSnapshot();
}

/// The output of a completed operation, ready to preview / save / share.
class ProcessingResult {
  const ProcessingResult({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
    this.summaryLines = const [],
  });

  final String fileName;
  final Uint8List bytes;
  final String mimeType;

  /// Optional "Original: 18 MB / Compressed: 7 MB / Saved 60%" style lines.
  final List<String> summaryLines;

  int get sizeBytes => bytes.length;
}
