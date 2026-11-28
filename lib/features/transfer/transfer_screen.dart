import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/app_user.dart';
import '../../data/models/pet.dart';
import '../../data/repositories/repository_exception.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../pets/pet_avatar.dart';

/// Shown wherever a transfer is offered (README, "Sahiplendirme").
const petvetNote =
    'Uygulama içi devir, PETVET\'teki yasal sahip değişikliği bildiriminin yerine geçmez.';

/// The owner offers one pet to another owner found by share code.
class TransferScreen extends ConsumerWidget {
  const TransferScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pets = ref.watch(myPetsProvider);
    if (pets.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final pet = pets.value?.where((p) => p.id == petId).firstOrNull;
    if (pet == null) {
      return const Center(child: Text('Hayvan bulunamadı.'));
    }
    return _TransferForm(pet: pet);
  }
}

class _TransferForm extends ConsumerStatefulWidget {
  const _TransferForm({required this.pet});

  final Pet pet;

  @override
  ConsumerState<_TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<_TransferForm> {
  final _code = TextEditingController();
  AppUser? _receiver;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    if (_busy) return;
    final code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Alıcının paylaşım kodunu gir.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _receiver = null;
    });
    String? error;
    AppUser? found;
    try {
      found = await ref.read(userRepositoryProvider).findByShareCode(code);
      if (found == null) {
        error = 'Bu koda sahip bir kullanıcı bulunamadı.';
      } else if (found.id == widget.pet.ownerId) {
        error = 'Bu senin kendi kodun.';
      } else if (found.role != UserRole.owner) {
        error = 'Hayvanlar sadece hayvan sahiplerine devredilebilir.';
      }
    } catch (_) {
      error = 'Kullanıcı aranamadı. Lütfen tekrar dene.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _receiver = error == null ? found : null;
    });
  }

  Future<void> _send() async {
    final receiver = _receiver;
    if (_busy || receiver == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(transferRepositoryProvider).sendTransfer(
            petId: widget.pet.id,
            fromOwnerId: widget.pet.ownerId,
            toOwnerId: receiver.id,
          );
      if (mounted) context.pop();
      return;
    } on RepositoryException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Devir isteği gönderilemedi. Lütfen tekrar dene.';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    const gap = SizedBox(height: 16);
    final receiver = _receiver;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${widget.pet.name} adlı hayvanı devret',
            style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Alıcı isteği kendi hesabından kabul edince ${widget.pet.name} sağlık '
          'belgeleriyle birlikte onun listesine geçer. Bekleyen eşleşme '
          'istekleri iptal edilir.',
          style: muted,
        ),
        gap,
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Alıcının paylaşım kodu',
            hintText: 'VM-XXXX',
            helperText: 'Alıcı bu kodu kendi profil sayfasında görür.',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) {
            if (_receiver != null || _error != null) {
              setState(() {
                _receiver = null;
                _error = null;
              });
            }
          },
          onSubmitted: (_) => _find(),
        ),
        const SizedBox(height: 8),
        if (receiver == null)
          OutlinedButton(
            onPressed: _busy ? null : _find,
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Kişiyi bul'),
          ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (receiver != null) ...[
          gap,
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: PetAvatar(petId: widget.pet.id, radius: 22),
              title: Text('${widget.pet.name} → ${receiver.name}'),
              subtitle: Text(receiver.shareCode),
            ),
          ),
          gap,
          Text(petvetNote, style: muted),
          gap,
          FilledButton(
            onPressed: _busy ? null : _send,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Devir isteği gönder'),
          ),
        ],
      ],
    );
  }
}
