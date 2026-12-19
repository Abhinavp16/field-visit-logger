import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/visit.dart';
import '../providers.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key});
  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitState();
}

class _LogVisitState extends ConsumerState<LogVisitScreen> {
  final form = GlobalKey<FormState>();
  final shop = TextEditingController(), note = TextEditingController();
  VisitOutcome? outcome;
  bool saving = false;

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final visit = Visit(
        id: const Uuid().v4(),
        createdAt: DateTime.now(),
        shopName: shop.text.trim(),
        outcome: outcome!,
        note: note.text.trim().isEmpty ? null : note.text.trim(),
      );
      await ref.read(repositoryProvider).insert(visit);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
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
        key: form,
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
              onPressed: saving ? null : save,
              child: Text(saving ? 'Saving...' : 'Save visit'),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _shopField() => TextFormField(
    controller: shop,
    enabled: !saving,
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
    onChanged: saving ? null : (v) => outcome = v,
    validator: (v) => v == null ? 'Choose an outcome' : null,
  );
  Widget _noteField() => TextFormField(
    controller: note,
    enabled: !saving,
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
