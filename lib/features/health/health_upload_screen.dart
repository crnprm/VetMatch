import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/image_limits.dart';
import '../../data/models/breed_rule.dart';
import '../../data/models/clinic.dart';
import '../../data/models/health_record.dart';
import '../../data/models/pet.dart';
import '../../data/repositories/repository_exception.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';
import '../pets/pet_labels.dart';

/// Sends a test report of one pet to a vet for approval.
class HealthUploadScreen extends ConsumerWidget {
  const HealthUploadScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(myPetsProvider);
    final rules = ref.watch(breedRulesProvider);
    if (pets.isLoading || rules.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final pet = pets.value?.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return const Center(child: Text('Hayvan bulunamadı.'));
    }
    final rule = rules.value?[pet.breed];
    if (rule == null || rule.requiredTests.isEmpty) {
      return const Center(child: Text('Bu ırk için gerekli test tanımlı değil.'));
    }
    if (pet.neutered) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Kısırlaştırılmış hayvanlar eşleşmeye katılamadığı için belge yüklenmez.',
            textAlign: .center,
          ),
        ),
      );
    }
    final records = ref.watch(petRecordsProvider(petId));
    if (records.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final tests = uploadableTests(rule, records.value ?? const [], DateTime.now());
    if (tests.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Her test için bir belge zaten onay bekliyor ya da onaylı ve geçerli.',
            textAlign: .center,
          ),
        ),
      );
    }
    return _UploadForm(pet: pet, tests: tests);
  }
}

/// Tests of [rule] a new report can be sent for: none pending and none
/// approved and still valid, so the vet doesn't get the same test twice.
List<String> uploadableTests(BreedRule rule, List<HealthRecord> records, DateTime now) => [
      for (final t in rule.requiredTests)
        if (!records.any((r) =>
            r.testType == t.testType &&
            (r.status == HealthStatus.pending ||
                (r.status == HealthStatus.approved &&
                    r.validUntil != null &&
                    r.validUntil!.isAfter(now)))))
          t.testType,
    ];

class _UploadForm extends ConsumerStatefulWidget {
  const _UploadForm({required this.pet, required this.tests});

  final Pet pet;
  final List<String> tests;

  @override
  ConsumerState<_UploadForm> createState() => _UploadFormState();
}

class _UploadFormState extends ConsumerState<_UploadForm> {
  final _formKey = GlobalKey<FormState>();
  // Preselected when the breed needs only one test.
  late String? _testType = widget.tests.length == 1 ? widget.tests.single : null;
  String? _clinicId;
  String? _vetId;
  Uint8List? _imageBytes;
  String? _imageBase64;
  String? _imageError;
  String? _error;
  bool _saving = false;

  Future<void> _pickImage() async {
    // Values from ADR-001.
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 70,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final encoded = base64Encode(bytes);
    setState(() {
      if (encoded.length > maxImageBase64Length) {
        _imageError =
            'Fotoğraf çok büyük. Belgeyi kırparak ya da daha yakından çekip tekrar dene.';
      } else {
        _imageBytes = bytes;
        _imageBase64 = encoded;
        _imageError = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final valid = _formKey.currentState!.validate();
    if (_imageBase64 == null) {
      setState(() => _imageError ??= 'Belgenin fotoğrafını seç.');
    }
    if (!valid || _imageBase64 == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    // Taken before the await: once the record is saved this form can be
    // replaced by the "already sent" message, and its context is gone.
    final router = GoRouter.of(context);
    try {
      await ref.read(healthRepositoryProvider).submitRecord(
            petId: widget.pet.id,
            ownerId: widget.pet.ownerId,
            testType: _testType!,
            vetId: _vetId!,
            clinicId: _clinicId!,
            imageBase64: _imageBase64!,
          );
      router.pop();
      return;
    } on RepositoryException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Belge gönderilemedi. Lütfen tekrar dene.';
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 16);
    // Only clinics with a vet, since the report has to go to one.
    final clinics = [
      for (final c in ref.watch(clinicsProvider).value ?? const <Clinic>[])
        if (ref.watch(clinicVetsProvider(c.id)).value?.isNotEmpty ?? false) c,
    ];
    final vets = _clinicId == null
        ? null
        : ref.watch(clinicVetsProvider(_clinicId!));
    final noVets = vets?.value?.isEmpty ?? false;

    return Form(
      key: _formKey,
      // Clears an error as soon as the field is fixed.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Sağlık belgesi yükle', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            '${widget.pet.name} için test raporunu seçtiğin veterinerin onayına gönder.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _testType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Test',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final t in widget.tests)
                DropdownMenuItem(
                  value: t,
                  child: Text(testLabel(t), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (t) => setState(() => _testType = t),
            validator: (v) => v == null ? 'Testi seç.' : null,
          ),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _clinicId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Klinik',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in clinics)
                DropdownMenuItem(
                  value: c.id,
                  child: Text(c.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() {
              _clinicId = id;
              _vetId = null;
            }),
            validator: (v) => v == null ? 'Kliniği seç.' : null,
          ),
          gap,
          DropdownButtonFormField<String>(
            // Rebuilt when the clinic changes so the old vet is cleared.
            key: ValueKey(_clinicId),
            initialValue: _vetId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Veteriner',
              border: const OutlineInputBorder(),
              helperText: noVets ? 'Bu klinikte kayıtlı veteriner yok.' : null,
            ),
            items: [
              for (final v in vets?.value ?? const [])
                DropdownMenuItem(value: v.id, child: Text(v.name)),
            ],
            onChanged: _clinicId == null || noVets
                ? null
                : (id) => setState(() => _vetId = id),
            disabledHint: Text(
              _clinicId == null ? 'Önce kliniği seç' : 'Veteriner yok',
            ),
            validator: (v) => v == null ? 'Veterineri seç.' : null,
          ),
          gap,
          _imagePicker(theme),
          if (_imageError != null) ...[
            const SizedBox(height: 8),
            Text(_imageError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (_error != null) ...[
            gap,
            Text(
              _error!,
              textAlign: .center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          gap,
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Onaya gönder'),
          ),
        ],
      ),
    );
  }

  Widget _imagePicker(ThemeData theme) {
    final bytes = _imageBytes;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _pickImage,
        child: bytes == null
            ? SizedBox(
                height: 160,
                child: Column(
                  mainAxisAlignment: .center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 40, color: theme.colorScheme.primary),
                    const SizedBox(height: 8),
                    const Text('Belgenin fotoğrafını seç'),
                  ],
                ),
              )
            : Column(
                children: [
                  Image.memory(bytes, height: 240, fit: BoxFit.contain),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Değiştirmek için dokun',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
