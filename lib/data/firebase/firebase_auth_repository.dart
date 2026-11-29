import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/auth_repository.dart';
import '../repositories/repository_exception.dart';

class FirebaseAuthRepository implements AuthRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  @override
  Stream<String?> authStateChanges() => _auth.authStateChanges().map((u) => u?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw RepositoryException(switch (e.code) {
        'too-many-requests' => 'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.',
        'network-request-failed' => 'Bağlantı kurulamadı. İnternetini kontrol edip tekrar dene.',
        _ => 'E-posta ya da şifre hatalı.',
      });
    }
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw RepositoryException(switch (e.code) {
        'email-already-in-use' => 'Bu e-posta adresiyle zaten bir hesap var.',
        'weak-password' => 'Şifre en az 6 karakter olmalı.',
        'invalid-email' => 'E-posta adresi geçersiz.',
        'network-request-failed' => 'Bağlantı kurulamadı. İnternetini kontrol edip tekrar dene.',
        _ => 'Hesap oluşturulamadı. Lütfen tekrar dene.',
      });
    }
    final uid = credential.user!.uid;
    final batch = _db.batch()
      ..set(_db.doc('users/$uid'), {
        'role': 'owner',
        'name': name,
        'shareCode': await _newShareCode(),
      })
      ..set(_db.doc('users/$uid/private/contact'), {'phone': phone});
    await batch.commit();
  }

  /// A short code such as `VM-4K7Q` that no other user has. Letters and
  /// digits that look alike (0/O, 1/I) are left out.
  Future<String> _newShareCode() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    while (true) {
      final code = 'VM-${[for (var i = 0; i < 4; i++) chars[random.nextInt(chars.length)]].join()}';
      final taken = await _db.collection('users').where('shareCode', isEqualTo: code).limit(1).get();
      if (taken.docs.isEmpty) return code;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
