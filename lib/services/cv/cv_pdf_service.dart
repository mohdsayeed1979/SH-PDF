import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/cv_data.dart';

enum CvTemplate {
  modern('Modern', 'Accent sidebar, bold name, clean sections'),
  minimal('Minimal', 'Single column, lots of whitespace, ATS-friendly'),
  classic('Classic', 'Traditional serif headings, centred header');

  const CvTemplate(this.label, this.description);
  final String label;
  final String description;
}

/// Renders [CvData] to a print-ready PDF using one of the built-in templates.
/// Pure Dart (`pdf` package) — works on every platform.
class CvPdfService {
  const CvPdfService();

  Future<Uint8List> build(CvData cv, CvTemplate template) async {
    final doc = pw.Document(title: '${cv.fullName} CV', author: 'SH PDF');

    final page = switch (template) {
      CvTemplate.modern => _modern(cv),
      CvTemplate.minimal => _minimal(cv),
      CvTemplate.classic => _classic(cv),
    };
    doc.addPage(page);
    return Uint8List.fromList(await doc.save());
  }

  // --- Shared helpers ---

  PdfColor get _accent => PdfColor.fromInt(0xFF2F6BFF);
  PdfColor get _ink => PdfColor.fromInt(0xFF1A1D24);
  PdfColor get _muted => PdfColor.fromInt(0xFF5B6472);

  List<pw.Widget> _contactLine(CvData cv) {
    final parts = [
      if (cv.email.isNotEmpty) cv.email,
      if (cv.phone.isNotEmpty) cv.phone,
      if (cv.location.isNotEmpty) cv.location,
      if (cv.website.isNotEmpty) cv.website,
    ];
    if (parts.isEmpty) return [];
    return [
      pw.Text(
        parts.join('  •  '),
        style: pw.TextStyle(fontSize: 9.5, color: _muted),
      ),
    ];
  }

  pw.Widget _sectionTitle(String text, {PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 4),
    child: pw.Text(
      text.toUpperCase(),
      style: pw.TextStyle(
        fontSize: 11,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 1.1,
        color: color ?? _accent,
      ),
    ),
  );

  List<pw.Widget> _experience(CvData cv) => [
    for (final e in cv.experience)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    [e.role, e.company].where((s) => s.isNotEmpty).join(' — '),
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                if (e.period.isNotEmpty)
                  pw.Text(
                    e.period,
                    style: pw.TextStyle(fontSize: 9, color: _muted),
                  ),
              ],
            ),
            if (e.details.isNotEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 2),
                child: pw.Text(
                  e.details,
                  style: pw.TextStyle(fontSize: 9.5, color: _ink),
                ),
              ),
          ],
        ),
      ),
  ];

  List<pw.Widget> _education(CvData cv) => [
    for (final e in cv.education)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              [
                e.qualification,
                e.institution,
              ].where((s) => s.isNotEmpty).join(' — '),
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (e.period.isNotEmpty)
              pw.Text(
                e.period,
                style: pw.TextStyle(fontSize: 9, color: _muted),
              ),
            if (e.details.isNotEmpty)
              pw.Text(
                e.details,
                style: pw.TextStyle(fontSize: 9.5, color: _ink),
              ),
          ],
        ),
      ),
  ];

  pw.Widget _chips(List<String> items) => pw.Wrap(
    spacing: 5,
    runSpacing: 5,
    children: [
      for (final s in items)
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFEEF1F6),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Text(s, style: const pw.TextStyle(fontSize: 9)),
        ),
    ],
  );

  // --- Templates ---

  pw.Page _modern(CvData cv) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (context) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 170,
            height: double.infinity,
            color: _accent,
            padding: const pw.EdgeInsets.all(20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  cv.fullName.isEmpty ? 'Your Name' : cv.fullName,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                if (cv.headline.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(
                      cv.headline,
                      style: pw.TextStyle(fontSize: 10, color: PdfColors.white),
                    ),
                  ),
                pw.SizedBox(height: 16),
                for (final line in [
                  cv.email,
                  cv.phone,
                  cv.location,
                  cv.website,
                ].where((s) => s.isNotEmpty))
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text(
                      line,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.white,
                      ),
                    ),
                  ),
                if (cv.skills.isNotEmpty) ...[
                  pw.SizedBox(height: 12),
                  pw.Text(
                    'SKILLS',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  for (final s in cv.skills)
                    pw.Text(
                      '• $s',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.white,
                      ),
                    ),
                ],
                if (cv.languages.isNotEmpty) ...[
                  pw.SizedBox(height: 12),
                  pw.Text(
                    'LANGUAGES',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  for (final s in cv.languages)
                    pw.Text(
                      '• $s',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.white,
                      ),
                    ),
                ],
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.all(24),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (cv.summary.isNotEmpty) ...[
                    _sectionTitle('Profile'),
                    pw.Text(
                      cv.summary,
                      style: pw.TextStyle(fontSize: 9.5, color: _ink),
                    ),
                  ],
                  if (cv.experience.isNotEmpty) ...[
                    _sectionTitle('Experience'),
                    ..._experience(cv),
                  ],
                  if (cv.education.isNotEmpty) ...[
                    _sectionTitle('Education'),
                    ..._education(cv),
                  ],
                  if (cv.certifications.isNotEmpty) ...[
                    _sectionTitle('Certifications'),
                    for (final c in cv.certifications)
                      pw.Text(
                        '• $c',
                        style: pw.TextStyle(fontSize: 9.5, color: _ink),
                      ),
                  ],
                  if (cv.projects.isNotEmpty) ...[
                    _sectionTitle('Projects'),
                    for (final p in cv.projects)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 5),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              p.name,
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            if (p.description.isNotEmpty)
                              pw.Text(
                                p.description,
                                style: pw.TextStyle(fontSize: 9.5, color: _ink),
                              ),
                          ],
                        ),
                      ),
                  ],
                  if (cv.references.isNotEmpty) ...[
                    _sectionTitle('References'),
                    for (final r in cv.references)
                      pw.Text(
                        '• $r',
                        style: pw.TextStyle(fontSize: 9.5, color: _ink),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Page _minimal(CvData cv) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(38),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            cv.fullName.isEmpty ? 'Your Name' : cv.fullName,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          if (cv.headline.isNotEmpty)
            pw.Text(
              cv.headline,
              style: pw.TextStyle(fontSize: 11, color: _muted),
            ),
          pw.SizedBox(height: 4),
          ..._contactLine(cv),
          pw.Divider(color: PdfColor.fromInt(0xFFD9DEE7)),
          if (cv.summary.isNotEmpty) ...[
            _sectionTitle('Summary', color: _ink),
            pw.Text(cv.summary, style: pw.TextStyle(fontSize: 10, color: _ink)),
          ],
          if (cv.experience.isNotEmpty) ...[
            _sectionTitle('Experience', color: _ink),
            ..._experience(cv),
          ],
          if (cv.education.isNotEmpty) ...[
            _sectionTitle('Education', color: _ink),
            ..._education(cv),
          ],
          if (cv.skills.isNotEmpty) ...[
            _sectionTitle('Skills', color: _ink),
            _chips(cv.skills),
          ],
          if (cv.languages.isNotEmpty) ...[
            _sectionTitle('Languages', color: _ink),
            _chips(cv.languages),
          ],
          if (cv.certifications.isNotEmpty) ...[
            _sectionTitle('Certifications', color: _ink),
            for (final c in cv.certifications)
              pw.Bullet(text: c, style: const pw.TextStyle(fontSize: 10)),
          ],
          if (cv.projects.isNotEmpty) ...[
            _sectionTitle('Projects', color: _ink),
            for (final p in cv.projects)
              pw.Bullet(
                text: [
                  p.name,
                  p.description,
                ].where((s) => s.isNotEmpty).join(' — '),
                style: const pw.TextStyle(fontSize: 10),
              ),
          ],
          if (cv.references.isNotEmpty) ...[
            _sectionTitle('References', color: _ink),
            for (final r in cv.references)
              pw.Bullet(text: r, style: const pw.TextStyle(fontSize: 10)),
          ],
        ],
      ),
    );
  }

  pw.Page _classic(CvData cv) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  cv.fullName.isEmpty ? 'Your Name' : cv.fullName,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                if (cv.headline.isNotEmpty)
                  pw.Text(
                    cv.headline,
                    style: pw.TextStyle(fontSize: 11, color: _muted),
                  ),
                pw.SizedBox(height: 3),
                ..._contactLine(cv),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Divider(thickness: 1.2, color: _ink),
          if (cv.summary.isNotEmpty) ...[
            _sectionTitle('Objective', color: _ink),
            pw.Text(cv.summary, style: pw.TextStyle(fontSize: 10, color: _ink)),
          ],
          if (cv.experience.isNotEmpty) ...[
            _sectionTitle('Professional Experience', color: _ink),
            ..._experience(cv),
          ],
          if (cv.education.isNotEmpty) ...[
            _sectionTitle('Education', color: _ink),
            ..._education(cv),
          ],
          if (cv.skills.isNotEmpty) ...[
            _sectionTitle('Skills', color: _ink),
            pw.Text(
              cv.skills.join(',  '),
              style: pw.TextStyle(fontSize: 10, color: _ink),
            ),
          ],
          if (cv.languages.isNotEmpty) ...[
            _sectionTitle('Languages', color: _ink),
            pw.Text(
              cv.languages.join(',  '),
              style: pw.TextStyle(fontSize: 10, color: _ink),
            ),
          ],
          if (cv.certifications.isNotEmpty) ...[
            _sectionTitle('Certifications', color: _ink),
            for (final c in cv.certifications)
              pw.Bullet(text: c, style: const pw.TextStyle(fontSize: 10)),
          ],
          if (cv.references.isNotEmpty) ...[
            _sectionTitle('References', color: _ink),
            for (final r in cv.references)
              pw.Bullet(text: r, style: const pw.TextStyle(fontSize: 10)),
          ],
        ],
      ),
    );
  }
}
