import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/feedback/feedback_bloc.dart';
import '../../core/theme.dart';
import '../../data/models/feedback_entry.dart';
import '../widgets/common.dart';

/// Screen 3: what went wrong.
class BugDescriptionScreen extends StatefulWidget {
  final BugReport initial;
  const BugDescriptionScreen({super.key, required this.initial});

  @override
  State<BugDescriptionScreen> createState() => _BugDescriptionScreenState();
}

class _BugDescriptionScreenState extends State<BugDescriptionScreen> {
  static const severities = {
    'Low': Color(0xFF17B26A),
    'Medium': Color(0xFFF5A524),
    'High': Color(0xFFF76808),
    'Critical': Color(0xFFE5484D),
  };

  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial.title);
  late final _desc = TextEditingController(text: widget.initial.description);
  late final _device = TextEditingController(text: widget.initial.device);
  late String _severity = widget.initial.severity;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _device.dispose();
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<FeedbackBloc>().add(BugDescriptionSubmitted(BugReport(
          title: _title.text.trim(),
          description: _desc.text.trim(),
          device: _device.text.trim(),
          severity: _severity,
        )));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
        children: [
          const StepHeader(
            index: 1,
            eyebrow: 'Step 2 of 3',
            title: 'What went wrong?',
            subtitle: 'Steps to reproduce, what you expected, and what actually happened.',
          ),
          const SizedBox(height: 26),
          StaggerIn(children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Short title', hintText: 'e.g. App crashes on payment'),
              validator: (v) => (v == null || v.trim().length < 4) ? 'Add a short title' : null,
            ),
            const SizedBox(height: 16),
            const Text('SEVERITY', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final e in severities.entries)
                ChoiceChip(
                  label: Text(e.key),
                  selected: _severity == e.key,
                  onSelected: (_) => setState(() => _severity = e.key),
                  showCheckmark: false,
                  selectedColor: e.value.withOpacity(0.18),
                  side: BorderSide(color: _severity == e.key ? e.value : AppColors.line),
                  labelStyle: TextStyle(
                      fontWeight: FontWeight.w700, color: _severity == e.key ? e.value : AppColors.ink),
                ),
            ]),
            const SizedBox(height: 16),
            TextFormField(
              controller: _desc,
              minLines: 5,
              maxLines: 10,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Detailed description',
                alignLabelWithHint: true,
                hintText: '1. Open…\n2. Tap…\nExpected: …\nActual: …',
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 15) ? 'Please describe the issue (at least 15 characters)' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _device,
              decoration: const InputDecoration(
                labelText: 'User device',
                helperText: 'Auto-detected. Edit if the bug happened on another device.',
                prefixIcon: Icon(Icons.smartphone_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Device is required' : null,
            ),
            const SizedBox(height: 26),
            PrimaryButton(label: 'Continue', icon: Icons.arrow_forward_rounded, onPressed: _next),
          ]),
        ],
      ),
    );
  }
}
