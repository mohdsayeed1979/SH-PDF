import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../app/services_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/status_views.dart';
import '../../../core/widgets/tool_scaffold.dart';
import '../../../models/cv_data.dart';
import '../../../models/tool.dart';
import '../../../services/cv/cv_pdf_service.dart';

/// Capture / edit CV content, persisted locally (spec §21).
class EditCvScreen extends StatefulWidget {
  const EditCvScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<EditCvScreen> createState() => _EditCvScreenState();
}

class _EditCvScreenState extends State<EditCvScreen> {
  late CvData _cv;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _cv = ServicesScope.of(context).cv.load();
      _loaded = true;
    }
  }

  Future<void> _save() async {
    await ServicesScope.of(context).cv.save(_cv);
    if (mounted) {
      showResultSnackBar(context, message: 'CV saved on this device');
    }
  }

  Widget _field(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: TextFormField(
        initialValue: value,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label),
        onChanged: onChanged,
      ),
    );
  }

  Widget _chips(
    String label,
    List<String> items,
    void Function(List<String>) onChanged,
  ) {
    final controller = TextEditingController();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < items.length; i++)
                InputChip(
                  label: Text(items[i]),
                  onDeleted: () {
                    final next = [...items]..removeAt(i);
                    onChanged(next);
                  },
                ),
            ],
          ),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Add $label and press enter',
              isDense: true,
            ),
            onSubmitted: (v) {
              if (v.trim().isEmpty) return;
              onChanged([...items, v.trim()]);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();

    return ToolScaffold(
      tool: widget.tool,
      primaryAction: FilledButton.icon(
        onPressed: _save,
        icon: const Icon(Icons.save_rounded),
        label: const Text('Save CV'),
      ),
      children: [
        ToolSection(
          title: 'Personal information',
          child: Column(
            children: [
              _field('Full name', _cv.fullName, (v) => _cv.fullName = v),
              _field(
                'Headline (e.g. Senior Nurse)',
                _cv.headline,
                (v) => _cv.headline = v,
              ),
              _field('Email', _cv.email, (v) => _cv.email = v),
              _field('Phone', _cv.phone, (v) => _cv.phone = v),
              _field('Location', _cv.location, (v) => _cv.location = v),
              _field('Website / LinkedIn', _cv.website, (v) => _cv.website = v),
            ],
          ),
        ),
        ToolSection(
          title: 'Professional summary',
          child: _field(
            'Summary',
            _cv.summary,
            (v) => _cv.summary = v,
            maxLines: 4,
          ),
        ),
        _RepeatingSection<CvExperience>(
          title: 'Experience',
          items: _cv.experience,
          onChanged: (v) => setState(() => _cv.experience = v),
          create: CvExperience.new,
          builder: (e, update) => Column(
            children: [
              _field('Role', e.role, (v) {
                e.role = v;
                update();
              }),
              _field('Company', e.company, (v) {
                e.company = v;
                update();
              }),
              _field('Period (e.g. 2020 – 2023)', e.period, (v) {
                e.period = v;
                update();
              }),
              _field('Details', e.details, (v) {
                e.details = v;
                update();
              }, maxLines: 3),
            ],
          ),
        ),
        _RepeatingSection<CvEducation>(
          title: 'Education',
          items: _cv.education,
          onChanged: (v) => setState(() => _cv.education = v),
          create: CvEducation.new,
          builder: (e, update) => Column(
            children: [
              _field('Qualification', e.qualification, (v) {
                e.qualification = v;
                update();
              }),
              _field('Institution', e.institution, (v) {
                e.institution = v;
                update();
              }),
              _field('Period', e.period, (v) {
                e.period = v;
                update();
              }),
              _field('Details', e.details, (v) {
                e.details = v;
                update();
              }, maxLines: 2),
            ],
          ),
        ),
        _RepeatingSection<CvProject>(
          title: 'Projects',
          items: _cv.projects,
          onChanged: (v) => setState(() => _cv.projects = v),
          create: CvProject.new,
          builder: (e, update) => Column(
            children: [
              _field('Name', e.name, (v) {
                e.name = v;
                update();
              }),
              _field('Description', e.description, (v) {
                e.description = v;
                update();
              }, maxLines: 2),
              _field('Link', e.link, (v) {
                e.link = v;
                update();
              }),
            ],
          ),
        ),
        _chips('skills', _cv.skills, (v) => setState(() => _cv.skills = v)),
        _chips(
          'languages',
          _cv.languages,
          (v) => setState(() => _cv.languages = v),
        ),
        _chips(
          'certifications',
          _cv.certifications,
          (v) => setState(() => _cv.certifications = v),
        ),
        _chips(
          'references',
          _cv.references,
          (v) => setState(() => _cv.references = v),
        ),
      ],
    );
  }
}

class _RepeatingSection<T> extends StatefulWidget {
  const _RepeatingSection({
    super.key,
    required this.title,
    required this.items,
    required this.onChanged,
    required this.create,
    required this.builder,
  });

  final String title;
  final List<T> items;
  final ValueChanged<List<T>> onChanged;
  final T Function() create;
  final Widget Function(T item, VoidCallback update) builder;

  @override
  State<_RepeatingSection<T>> createState() => _RepeatingSectionState<T>();
}

class _RepeatingSectionState<T> extends State<_RepeatingSection<T>> {
  late final List<T> _items = [...widget.items];

  void _commit() => widget.onChanged([..._items]);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ToolSection(
      title: widget.title,
      trailing: TextButton.icon(
        onPressed: () {
          setState(() => _items.add(widget.create()));
          _commit();
        },
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add'),
      ),
      child: Column(
        children: [
          if (_items.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text('None added yet.', style: theme.textTheme.bodySmall),
            ),
          for (var i = 0; i < _items.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Column(
                children: [
                  widget.builder(_items[i], _commit),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() => _items.removeAt(i));
                        _commit();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Remove'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Choose a template and export the CV to PDF (spec §21).
class DesignCvScreen extends StatefulWidget {
  const DesignCvScreen({super.key, required this.tool});
  final Tool tool;

  @override
  State<DesignCvScreen> createState() => _DesignCvScreenState();
}

class _DesignCvScreenState extends State<DesignCvScreen> {
  CvTemplate _template = CvTemplate.modern;
  late CvData _cv;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _cv = ServicesScope.of(context).cv.load();
      _loaded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final service = ServicesScope.of(context).cvPdf;

    if (_cv.isEmpty) {
      return ToolScaffold(
        tool: widget.tool,
        children: const [
          EmptyState(
            icon: Icons.badge_outlined,
            title: 'Your CV is empty',
            message:
                'Add your details in "Edit CV" first, then come back here '
                'to pick a template and export.',
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.tool.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final t in CvTemplate.values)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: _template == t,
                      onSelected: (_) => setState(() => _template = t),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PdfPreview(
                key: ValueKey(_template),
                build: (_) => service.build(_cv, _template),
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
                pdfFileName:
                    '${_cv.fullName.isEmpty ? 'cv' : _cv.fullName} CV.pdf',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
