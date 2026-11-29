import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/clinic.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';

/// Phone, address and opening hours of the signed-in vet's clinic.
class ClinicEditScreen extends ConsumerWidget {
  const ClinicEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinicId = ref.watch(currentUserProvider).value?.clinicId;
    final clinics = ref.watch(clinicsProvider);
    if (clinics.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final clinic = clinics.value?.where((c) => c.id == clinicId).firstOrNull;
    if (clinic == null) {
      return const Center(child: Text('Klinik bulunamadı.'));
    }
    return _ClinicForm(clinic: clinic);
  }
}

class _ClinicForm extends ConsumerStatefulWidget {
  const _ClinicForm({required this.clinic});

  final Clinic clinic;

  @override
  ConsumerState<_ClinicForm> createState() => _ClinicFormState();
}

class _ClinicFormState extends ConsumerState<_ClinicForm> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.clinic.phone);
  late final _address = TextEditingController(text: widget.clinic.address);
  late final _hours = TextEditingController(text: widget.clinic.workingHours.join('\n'));
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(clinicRepositoryProvider)
          .updateClinicInfo(
            widget.clinic.id,
            phone: _phone.text.trim(),
            address: _address.text.trim(),
            workingHours: [
              for (final line in _hours.text.split('\n'))
                if (line.trim().isNotEmpty) line.trim(),
            ],
          );
      if (mounted) context.pop();
    } catch (_) {
      setState(() {
        _saving = false;
        _error = 'Bilgiler kaydedilemedi. Lütfen tekrar dene.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder();
    const gap = SizedBox(height: 16);
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.clinic.name, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 20),
          TextFormField(
            controller: _phone,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(labelText: 'Telefon', border: border),
            keyboardType: TextInputType.phone,
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
              return digits.length < 10 ? 'Geçerli bir telefon numarası yaz.' : null;
            },
          ),
          gap,
          TextFormField(
            controller: _address,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(labelText: 'Adres', border: border),
            maxLength: 200,
            minLines: 2,
            maxLines: 4,
            validator: (v) => (v == null || v.trim().length < 10) ? 'Kliniğin adresini yaz.' : null,
          ),
          gap,
          TextFormField(
            controller: _hours,
            decoration: const InputDecoration(
              labelText: 'Çalışma saatleri',
              hintText: 'Pazartesi–Cuma: 09:00–19:00',
              helperText: 'Her satır ayrı gösterilir.',
              border: border,
              alignLabelWithHint: true,
            ),
            minLines: 3,
            maxLines: 7,
          ),
          if (_error != null) ...[
            gap,
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          gap,
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
