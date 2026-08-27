/// Metadata about a loaded PDF, extracted without fully rendering it.
class PdfDocumentInfo {
  const PdfDocumentInfo({
    required this.pageCount,
    required this.isEncrypted,
    this.title,
    this.author,
  });

  final int pageCount;

  /// True when opening the document required (or would require) a password.
  final bool isEncrypted;

  final String? title;
  final String? author;
}
