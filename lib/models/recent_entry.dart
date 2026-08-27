/// A locally-stored record of one completed operation (spec §45).
/// Only metadata is stored — never the file contents, never uploaded anywhere.
class RecentEntry {
  RecentEntry({
    required this.toolId,
    required this.toolTitle,
    required this.inputName,
    required this.outputName,
    required this.outputSizeBytes,
    required this.timestamp,
    this.succeeded = true,
  });

  final String toolId;
  final String toolTitle;
  final String inputName;
  final String outputName;
  final int outputSizeBytes;
  final DateTime timestamp;
  final bool succeeded;

  Map<String, dynamic> toJson() => {
    'toolId': toolId,
    'toolTitle': toolTitle,
    'inputName': inputName,
    'outputName': outputName,
    'outputSizeBytes': outputSizeBytes,
    'timestamp': timestamp.toIso8601String(),
    'succeeded': succeeded,
  };

  factory RecentEntry.fromJson(Map<String, dynamic> j) => RecentEntry(
    toolId: j['toolId'] ?? '',
    toolTitle: j['toolTitle'] ?? '',
    inputName: j['inputName'] ?? '',
    outputName: j['outputName'] ?? '',
    outputSizeBytes: (j['outputSizeBytes'] ?? 0) as int,
    timestamp: DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
    succeeded: j['succeeded'] ?? true,
  );
}
