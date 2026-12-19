import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/visit.dart';
import '../providers.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key});
  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome? _outcome;
  bool _saving = false;
  bool _showErrors = false;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _saving = true);
    try {
      final visit = Visit(
        id: const Uuid().v4(),
        createdAt: DateTime.now(),
        shopName: _shop.text.trim(),
        outcome: _outcome!,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      await ref.read(repositoryProvider).insert(visit);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save on this device. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Form(
        key: _form,
        autovalidateMode: _showErrors
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.padding,
            vertical: 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Material(
                  shape: const CircleBorder(),
                  color: AppColors.neutral,
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => Navigator.maybePop(context),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowLeft01,
                      matchTextDirection: true,
                      color: AppColors.text,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text('Log a visit', style: AppTheme.title),
              Text(
                "Saved on this phone first. Syncs when you're online.",
                style: AppTheme.body.copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: 16),
              _label('Shop name'),
              TextFormField(
                controller: _shop,
                enabled: !_saving,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Enter shop name'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a shop name' : null,
              ),
              _label('Outcome'),
              _outcomeField(),
              const SizedBox(height: 8),
              _label('Note (optional)'),
              TextFormField(
                controller: _note,
                enabled: !_saving,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Add a note'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save visit'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _label(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: AppTheme.heading),
  );

  Widget _outcomeField() => FormField<VisitOutcome>(
    validator: (value) => value == null ? 'Choose an outcome' : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final pair in [
          [VisitOutcome.order, VisitOutcome.followUp],
          [VisitOutcome.declined, VisitOutcome.closed],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _chip(field, pair.first)),
                  const SizedBox(width: 8),
                  Expanded(child: _chip(field, pair.last)),
                ],
              ),
            ),
          ),
        if (field.hasError)
          Text(
            field.errorText!,
            style: AppTheme.label.copyWith(color: AppColors.failed),
          ),
      ],
    ),
  );

  Widget _chip(FormFieldState<VisitOutcome> field, VisitOutcome value) {
    final selected = field.value == value;
    final tint = AppColors.outcome(value);
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          foregroundColor: tint.ink,
          backgroundColor: tint.fill,
          shape: StadiumBorder(
            side: selected
                ? BorderSide(color: tint.ink, width: 2)
                : BorderSide.none,
          ),
        ),
        onPressed: _saving
            ? null
            : () {
                _outcome = value;
                field.didChange(value);
              },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected)
              HugeIcon(
                key: const Key('selected-outcome'),
                icon: HugeIcons.strokeRoundedCheckmarkCircle01,
                size: 20,
                color: tint.ink,
              )
            else
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tint.ink,
                ),
              ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value.label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium!
                    .copyWith(color: tint.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
