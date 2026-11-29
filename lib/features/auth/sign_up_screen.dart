import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/repositories/repository_exception.dart';
import '../../providers/repository_providers.dart';
import 'auth_background.dart';
import 'login_screen.dart';
import 'vet_match_logo.dart';

/// New pet owner account. Vets are created by the seed script only.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _password2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // On success the user is signed in and the router leaves this screen.
      await ref
          .read(authRepositoryProvider)
          .signUp(
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
            phone: _phone.text.trim(),
          );
    } on RepositoryException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Hesap oluşturulamadı. Lütfen tekrar dene.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const border = OutlineInputBorder();
    const gap = SizedBox(height: 16);
    final eye = IconButton(
      tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
      icon: Icon(
        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: () => setState(() => _obscure = !_obscure),
    );
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              // Bottom space keeps the form clear of the paws.
              padding: const EdgeInsets.fromLTRB(
                24,
                24,
                24,
                reachingPawsHeight,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        const Center(child: VetMatchLogo()),
                        const SizedBox(height: 12),
                        Text(
                          'Yeni hesap oluştur',
                          textAlign: .center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 32),
                        TextFormField(
                          controller: _name,
                          enabled: !_loading,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            labelText: 'Ad soyad',
                            prefixIcon: Icon(Icons.person_outline),
                            border: border,
                          ),
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          maxLength: 50,
                          validator: (v) => (v ?? '').trim().length < 2
                              ? 'Adını ve soyadını yaz.'
                              : null,
                        ),
                        gap,
                        TextFormField(
                          controller: _email,
                          enabled: !_loading,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            labelText: 'E-posta',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: border,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          autocorrect: false,
                          validator: (v) {
                            final email = v?.trim() ?? '';
                            if (email.isEmpty) return 'E-posta adresini gir.';
                            if (!emailPattern.hasMatch(email)) {
                              return 'Geçerli bir e-posta adresi gir.';
                            }
                            return null;
                          },
                        ),
                        gap,
                        TextFormField(
                          controller: _phone,
                          enabled: !_loading,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            labelText: 'Telefon',
                            hintText: '+90 5xx xxx xx xx',
                            helperText: 'Sadece eşleştiğin kişiler görür.',
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: border,
                          ),
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          validator: (v) {
                            final digits = (v ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            return digits.length < 10
                                ? 'Geçerli bir telefon numarası yaz.'
                                : null;
                          },
                        ),
                        gap,
                        TextFormField(
                          controller: _password,
                          enabled: !_loading,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'Şifre',
                            helperText: 'En az 6 karakter.',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: border,
                            suffixIcon: eye,
                          ),
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          // Firebase Auth rejects passwords shorter than 6.
                          validator: (v) => (v ?? '').length < 6
                              ? 'Şifre en az 6 karakter olmalı.'
                              : null,
                        ),
                        gap,
                        TextFormField(
                          controller: _password2,
                          enabled: !_loading,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          obscureText: _obscure,
                          decoration: const InputDecoration(
                            labelText: 'Şifre (tekrar)',
                            prefixIcon: Icon(Icons.lock_outline),
                            border: border,
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (v) => v != _password.text
                              ? 'Şifreler aynı değil.'
                              : null,
                        ),
                        if (_error != null) ...[
                          gap,
                          Text(
                            _error!,
                            textAlign: .center,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _loading ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: _loading
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Kayıt ol'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => context.go(loginPath),
                          child: const Text('Zaten hesabın var mı? Giriş yap'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
