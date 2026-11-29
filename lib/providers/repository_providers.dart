import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase/firebase_auth_repository.dart';
import '../data/firebase/firebase_block_repository.dart';
import '../data/firebase/firebase_clinic_repository.dart';
import '../data/firebase/firebase_health_repository.dart';
import '../data/firebase/firebase_match_repository.dart';
import '../data/firebase/firebase_pet_repository.dart';
import '../data/firebase/firebase_review_repository.dart';
import '../data/firebase/firebase_transfer_repository.dart';
import '../data/firebase/firebase_user_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/block_repository.dart';
import '../data/repositories/clinic_repository.dart';
import '../data/repositories/health_repository.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/pet_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/transfer_repository.dart';
import '../data/repositories/user_repository.dart';

// Firebase by default; --dart-define=USE_FAKE=true swaps in the fakes
// (see fake_overrides.dart).
final authRepositoryProvider = Provider<AuthRepository>((ref) => FirebaseAuthRepository());
final userRepositoryProvider = Provider<UserRepository>((ref) => FirebaseUserRepository());
final clinicRepositoryProvider = Provider<ClinicRepository>((ref) => FirebaseClinicRepository());
final reviewRepositoryProvider = Provider<ReviewRepository>((ref) => FirebaseReviewRepository());
final petRepositoryProvider = Provider<PetRepository>((ref) => FirebasePetRepository());
final healthRepositoryProvider = Provider<HealthRepository>((ref) => FirebaseHealthRepository());
final matchRepositoryProvider = Provider<MatchRepository>((ref) => FirebaseMatchRepository());
final blockRepositoryProvider = Provider<BlockRepository>((ref) => FirebaseBlockRepository());
final transferRepositoryProvider =
    Provider<TransferRepository>((ref) => FirebaseTransferRepository());

/// The signed-in uid, or null.
final authStateProvider = StreamProvider<String?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);
