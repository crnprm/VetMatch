import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/image_limits.dart';
import '../../core/turkey_places.dart';
import '../../data/models/app_user.dart';
import '../../data/models/contact.dart';
import '../../providers/match_providers.dart';
import '../../providers/repository_providers.dart';
import '../../providers/session_providers.dart';
import 'user_avatar.dart';

/// Waits for the user and their contact details, then shows the form.
class ProfileEditScreen extends ConsumerWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final contact = user == null ? null : ref.watch(contactProvider(user.id));
    if (user == null || contact == null || contact.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return _ProfileForm(user: user, contact: contact.value);
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user, required this.contact});

  final AppUser user;
  final Contact? contact;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.contact?.phone);
  late final _address = TextEditingController(text: widget.contact?.address);
  late String? _city = widget.user.city;
  late String? _district = widget.user.district;
  String? _newPhoto;
  String? _photoError;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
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

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final uid = widget.user.id;
    final repo = ref.read(userRepositoryProvider);
    final address = _address.text.trim();
    try {
      await repo.updateProfile(
        uid,
        name: _name.text.trim(),
        city: _city,
        district: _district,
      );
      await repo.setContact(
        uid,
        phone: _phone.text.trim(),
        address: address.isEmpty ? null : address,
      );
      if (_newPhoto != null) await repo.setUserPhoto(uid, _newPhoto!);
      // Contact is read once, not watched; read it again.
      ref.invalidate(contactProvider(uid));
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
    final districts = _city == null ? const <String>[] : turkeyDistricts[_city]!;
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _pickPhoto,
                  child: _newPhoto != null
                      ? CircleAvatar(
                          radius: 56,
                          backgroundImage: MemoryImage(base64Decode(_newPhoto!)),
                        )
                      : UserAvatar(uid: widget.user.id, radius: 56),
                ),
                TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Fotoğrafı değiştir'),
                ),
              ],
            ),
          ),
          if (_photoError != null)
            Text(
              _photoError!,
              textAlign: .center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          gap,
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Ad soyad', border: border),
            maxLength: 50,
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                (v == null || v.trim().length < 2) ? 'Adını ve soyadını yaz.' : null,
          ),
          gap,
          TextFormField(
            controller: _phone,
            decoration: const InputDecoration(
              labelText: 'Telefon',
              hintText: '+90 5xx xxx xx xx',
              border: border,
            ),
            keyboardType: TextInputType.phone,
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
              return digits.length < 10 ? 'Geçerli bir telefon numarası yaz.' : null;
            },
          ),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _city,
            decoration: const InputDecoration(labelText: 'İl', border: border),
            menuMaxHeight: 400,
            items: [
              for (final c in turkeyDistricts.keys)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() {
              _city = v;
              _district = null;
            }),
          ),
          gap,
          DropdownButtonFormField<String>(
            // Rebuilt when the province changes so the old district is cleared.
            key: ValueKey(_city),
            initialValue: _district,
            decoration: const InputDecoration(labelText: 'İlçe', border: border),
            menuMaxHeight: 400,
            items: [
              for (final d in districts) DropdownMenuItem(value: d, child: Text(d)),
            ],
            onChanged: _city == null ? null : (v) => setState(() => _district = v),
            validator: (v) =>
                _city != null && v == null ? 'İlçeni seç.' : null,
          ),
          gap,
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: 'Açık adres (isteğe bağlı)',
              helperText: 'Sadece eşleştiğin kişiler görür.',
              border: border,
            ),
            maxLength: 200,
            minLines: 2,
            maxLines: 4,
          ),
          if (_error != null) ...[
            gap,
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
