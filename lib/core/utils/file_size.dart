import 'dart:math' as math;

/// Formats a byte count as a short human string, e.g. `4.8 MB`, `812 KB`.
String formatBytes(int bytes, {int decimals = 1}) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  final i = (math.log(bytes) / math.log(1024)).floor().clamp(
    0,
    units.length - 1,
  );
  final value = bytes / math.pow(1024, i);
  final fixed = i == 0
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(decimals);
  return '$fixed ${units[i]}';
}

/// Percentage reduction between [original] and [compressed] byte counts.
/// Returns 0 when there was no reduction (never a negative "saving").
double reductionPercent(int original, int compressed) {
  if (original <= 0 || compressed >= original) return 0;
  return (original - compressed) / original * 100;
}
