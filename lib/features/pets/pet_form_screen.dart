import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/date_format.dart';
import '../../core/image_limits.dart';
import '../../core/router.dart';
import '../../data/models/pet.dart';
import '../../data/models/species.dart';
import '../../data/repositories/repository_exception.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/transfer_providers.dart';
import '../clinics/clinic_labels.dart';
import 'pet_avatar.dart';
import 'pet_labels.dart';

/// Adds a pet when [petId] is null, otherwise edits it.
class PetFormScreen extends ConsumerWidget {
  const PetFormScreen({super.key, this.petId});

  final String? petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (petId == null) return const _PetForm(initial: null);
    final pets = ref.watch(myPetsProvider);
    if (pets.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final pet = pets.value?.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return const Center(child: Text('Hayvan bulunamadı.'));
    }
    return _PetForm(initial: pet);
  }
}

class _PetForm extends ConsumerStatefulWidget {
  const _PetForm({required this.initial});

  /// Null when adding. Species and breed can only be chosen when adding.
  final Pet? initial;

  @override
  ConsumerState<_PetForm> createState() => _PetFormState();
}

class _PetFormState extends ConsumerState<_PetForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _chipNo = TextEditingController(text: widget.initial?.chipNo);
  late final _birthText = TextEditingController(
    text: widget.initial == null ? '' : formatDate(widget.initial!.birthDate),
  );
  late Species? _species = widget.initial?.species;
  late String? _breed = widget.initial?.breed;
  late Sex? _sex = widget.initial?.sex;
  late DateTime? _birthDate = widget.initial?.birthDate;
  late bool _neutered = widget.initial?.neutered ?? false;
  String? _newPhoto;
  String? _photoError;
  String? _chipTaken;
  String? _error;
  bool _saving = false;

  bool get _isAdding => widget.initial == null;

  @override
  void dispose() {
    _name.dispose();
    _chipNo.dispose();
    _birthText.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 70,
    );
    if (file == null) return;
    final encoded = base64Encode(await file.readAsBytes());
    setState(() {
      if (encoded.length > maxImageBase64Length) {
        _photoError = 'Fotoğraf çok büyük. Daha küçük bir fotoğraf seç.';
      } else {
        _newPhoto = encoded;
        _photoError = null;
      }
    });
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: now,
      helpText: 'Doğum tarihi',
      // Typing goes in the form field, which adds the dots itself.
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _birthText.text = formatDate(picked);
    });
  }

  bool get _asksChip => !noChipSpecies.contains(_species);

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(petRepositoryProvider);
    try {
      final initial = widget.initial;
      if (_asksChip &&
          await repo.isChipInUse(_chipNo.text.trim(), exceptPetId: initial?.id)) {
        if (mounted) {
          setState(() {
            _chipTaken = 'Bu çip numarası başka bir hayvana kayıtlı.';
            _saving = false;
          });
        }
        return;
      }
      if (initial == null) {
        final id = await repo.addPet(Pet(
          id: '',
          ownerId: ref.read(authRepositoryProvider).currentUid!,
          name: _name.text.trim(),
          species: _species!,
          breed: _breed!,
          sex: _sex!,
          birthDate: _birthDate!,
          neutered: _asksChip && _neutered,
          chipNo: _asksChip ? _chipNo.text.trim() : '',
          active: true,
        ));
        if (_newPhoto != null) await repo.setPetPhoto(id, _newPhoto!);
        if (mounted) context.go(petPath(id));
      } else {
        await repo.updatePet(initial.copyWith(
          name: _name.text.trim(),
          sex: _sex,
          birthDate: _birthDate,
          neutered: _asksChip && _neutered,
          chipNo: _asksChip ? _chipNo.text.trim() : '',
        ));
        if (_newPhoto != null) await repo.setPetPhoto(initial.id, _newPhoto!);
        if (mounted) context.pop();
      }
    } on RepositoryException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Kaydedilemedi. Lütfen tekrar dene.';
    }
    if (mounted) setState(() => _saving = false);
  }

  /// Pets are never deleted: the repository sets `active: false` and cancels
  /// their pending match requests in one batch.
  Future<void> _remove() async {
    final pet = widget.initial!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${pet.name} kaydını kaldır'),
        content: Text(
          '${pet.name} listenden ve eşleşme havuzundan çıkarılacak, bekleyen '
          'eşleşme istekleri iptal edilecek. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(petRepositoryProvider).deactivatePet(pet.id);
      if (mounted) context.go(petsPath);
      return;
    } on RepositoryException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Kayıt kaldırılamadı. Lütfen tekrar dene.';
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 16);
    return Form(
      key: _formKey,
      // Clears an error as soon as the field is fixed.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _isAdding ? 'Yeni hayvan' : 'Hayvanı düzenle',
            style: theme.textTheme.headlineSmall,
          ),
          gap,
          Center(child: _photoPicker()),
          if (_photoError != null) ...[
            const SizedBox(height: 8),
            Text(
              _photoError!,
              textAlign: .center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          gap,
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Adı',
              border: OutlineInputBorder(),
            ),
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Hayvanın adını gir.' : null,
          ),
          const SizedBox(height: 4),
          if (_isAdding) ...[
            DropdownButtonFormField<Species>(
              initialValue: _species,
              decoration: const InputDecoration(
                labelText: 'Tür',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final s in Species.values)
                  DropdownMenuItem(value: s, child: Text(speciesLabels[s]!)),
              ],
              onChanged: (s) => setState(() {
                _species = s;
                _breed = null;
              }),
              validator: (v) => v == null ? 'Türü seç.' : null,
            ),
            gap,
            DropdownButtonFormField<String>(
              // Rebuilt when the species changes so the old breed is cleared.
              key: ValueKey(_species),
              initialValue: _breed,
              decoration: const InputDecoration(
                labelText: 'Irk',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final b in breedsBySpecies[_species] ?? const <String>[])
                  DropdownMenuItem(value: b, child: Text(breedLabel(b))),
              ],
              onChanged: _species == null ? null : (b) => setState(() => _breed = b),
              disabledHint: const Text('Önce türü seç'),
              validator: (v) => v == null ? 'Irkı seç.' : null,
            ),
          ] else
            _LockedField(
              label: 'Tür ve ırk',
              value:
                  '${speciesLabels[_species]} · ${breedLabel(_breed!)}',
              note: 'Tür ve ırk sonradan değiştirilemez.',
            ),
          gap,
          DropdownButtonFormField<Sex>(
            initialValue: _sex,
            decoration: const InputDecoration(
              labelText: 'Cinsiyet',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in Sex.values)
                DropdownMenuItem(value: s, child: Text(sexLabels[s]!)),
            ],
            onChanged: (s) => setState(() => _sex = s),
            validator: (v) => v == null ? 'Cinsiyeti seç.' : null,
          ),
          gap,
          // Typed as digits; the dots go in by themselves. The calendar
          // button is the other way in.
          TextFormField(
            controller: _birthText,
            keyboardType: TextInputType.number,
            inputFormatters: [
              TextInputFormatter.withFunction((_, next) {
                final text = dotDateDigits(next.text);
                return TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
              }),
            ],
            onChanged: (text) => _birthDate = parseDate(text),
            decoration: InputDecoration(
              labelText: 'Doğum tarihi',
              hintText: 'gg.aa.yyyy',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Takvimden seç',
                onPressed: _pickBirthDate,
                icon: const Icon(Icons.calendar_today_outlined),
              ),
            ),
            validator: (text) {
              final now = DateTime.now();
              if (text == null || text.isEmpty) {
                return 'Doğum tarihini yaz ya da takvimden seç.';
              }
              final date = parseDate(text);
              if (date == null) return 'Tarihi gg.aa.yyyy olarak yaz.';
              if (date.isAfter(now)) return 'Doğum tarihi bugünden sonra olamaz.';
              if (date.isBefore(DateTime(now.year - 30))) {
                return 'Doğum tarihi 30 yıldan eski olamaz.';
              }
              return null;
            },
          ),
          if (_asksChip) ...[
            gap,
            TextFormField(
              controller: _chipNo,
              decoration: InputDecoration(
                labelText: 'Çip numarası',
                helperText: '15 haneli mikroçip numarası',
                errorText: _chipTaken,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_chipTaken != null) setState(() => _chipTaken = null);
              },
              keyboardType: TextInputType.number,
              maxLength: 15,
              validator: (v) => RegExp(r'^\d{15}$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Çip numarası 15 rakamdan oluşmalı.',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kısırlaştırılmış'),
              subtitle: const Text('Kısırlaştırılmış hayvanlar eşleşmeye katılamaz.'),
              value: _neutered,
              onChanged: (v) => setState(() => _neutered = v),
            ),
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
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isAdding ? 'Hayvanı ekle' : 'Kaydet'),
          ),
          if (!_isAdding &&
              ref.watch(outgoingTransfersProvider).value?[widget.initial!.id] != null) ...[
            const SizedBox(height: 24),
            Text(
              'Bu hayvan için bekleyen bir devir isteği var. Kaydı kaldırmak '
              'için önce devir isteğini iptal et.',
              textAlign: .center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ] else if (!_isAdding) ...[
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: _saving ? null : _remove,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Kaydı kaldır'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _photoPicker() {
    const radius = 48.0;
    final Widget avatar = _newPhoto != null
        ? CircleAvatar(
            radius: radius,
            backgroundImage: MemoryImage(base64Decode(_newPhoto!)),
          )
        : _isAdding
            ? const CircleAvatar(radius: radius, child: Icon(Icons.pets, size: radius))
            : PetAvatar(petId: widget.initial!.id, radius: radius);
    return Column(
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: _pickPhoto,
          child: avatar,
        ),
        TextButton.icon(
          onPressed: _pickPhoto,
          icon: const Icon(Icons.photo_camera_outlined, size: 18),
          label: Text(
            _isAdding && _newPhoto == null ? 'Fotoğraf seç' : 'Fotoğrafı değiştir',
          ),
        ),
      ],
    );
  }
}

class _LockedField extends StatelessWidget {
  const _LockedField({
    required this.label,
    required this.value,
    required this.note,
  });

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        helperText: note,
        border: const OutlineInputBorder(),
        enabled: false,
        suffixIcon: const Icon(Icons.lock_outline),
      ),
      child: Text(value),
    );
  }
}
