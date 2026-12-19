import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/visit.dart';
import '../providers.dart';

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

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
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
    appBar: AppBar(title: const Text('Log a visit')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _shopField(),
            const SizedBox(height: 12),
            _outcomeField(),
            const SizedBox(height: 24),
            _noteField(),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save visit'),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _shopField() => TextFormField(
    controller: _shop,
    enabled: !_saving,
    maxLength: 80,
    textCapitalization: TextCapitalization.words,
    decoration: const InputDecoration(
      labelText: 'Shop name',
      border: OutlineInputBorder(),
    ),
    validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a shop name' : null,
  );
  Widget _outcomeField() => DropdownButtonFormField<VisitOutcome>(
    decoration: const InputDecoration(
      labelText: 'Outcome',
      border: OutlineInputBorder(),
    ),
    items: [
      for (final value in VisitOutcome.values)
        DropdownMenuItem(value: value, child: Text(value.label)),
    ],
    onChanged: _saving ? null : (v) => _outcome = v,
    validator: (v) => v == null ? 'Choose an outcome' : null,
  );
  Widget _noteField() => TextFormField(
    controller: _note,
    enabled: !_saving,
    minLines: 3,
    maxLines: 5,
    maxLength: 500,
    textCapitalization: TextCapitalization.sentences,
    decoration: const InputDecoration(
      labelText: 'Note (optional)',
      alignLabelWithHint: true,
      border: OutlineInputBorder(),
    ),
  );
}
