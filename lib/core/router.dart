import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/clinics/clinic_detail_screen.dart';
import '../features/health/health_upload_screen.dart';
import '../features/home/home_screen.dart';
import '../features/matching/match_pet_screen.dart';
import '../features/matching/match_profile_screen.dart';
import '../features/matching/match_requests_screen.dart';
import '../features/matching/match_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/pets/my_pets_screen.dart';
import '../features/pets/pet_detail_screen.dart';
import '../features/pets/pet_form_screen.dart';
import '../features/profile/people_lists.dart';
import '../features/profile/profile_edit_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/transfer/transfer_screen.dart';
import '../features/vet/clinic_edit_screen.dart';
import '../features/vet/record_box.dart';
import '../features/vet/record_detail_screen.dart';
import '../features/vet/vet_records_screen.dart';
import '../providers/repository_providers.dart';

const loginPath = '/giris';
const signUpPath = '/kayit';
const homePath = '/';
const petsPath = '/hayvanlarim';
const matchPath = '/eslesme';
const profilePath = '/profil';
const profileEditPath = '$profilePath/duzenle';
const blockedPath = '$profilePath/engellenenler';
const spamPath = '$profilePath/spam';
const clinicPathPrefix = '/klinik/';
String clinicPath(String clinicId) => '$clinicPathPrefix$clinicId';
String petPath(String petId) => '$petsPath/$petId';
String editPetPath(String petId) => '$petsPath/$petId/duzenle';
const addPetPath = '$petsPath/ekle';
String uploadHealthPath(String petId) => '$petsPath/$petId/belge-yukle';
String transferPath(String petId) => '$petsPath/$petId/devret';
String matchPetPath(String myPetId) => '$matchPath/$myPetId';
String incomingPath(String myPetId) => '$matchPath/$myPetId/gelen';
String outgoingPath(String myPetId) => '$matchPath/$myPetId/gonderilen';
String matchProfilePath(String myPetId, String otherPetId) =>
    '$matchPath/$myPetId/hayvan/$otherPetId';
const clinicEditPath = '$profilePath/klinik';
const notificationsPath = '/bildirimler';
String vetRecordsPath(RecordBox box) => '/belgeler/${box.slug}';
String vetRecordPath(RecordBox box, String recordId) =>
    '/belgeler/${box.slug}/$recordId';

/// Sends signed-out users to the login screen and signed-in users away from it.
///
/// [placeholderHome] replaces the whole app with a single page; it is used
/// until the Firebase implementations arrive in Phase 2.
GoRouter buildRouter(Ref ref, {WidgetBuilder? placeholderHome}) {
  if (placeholderHome != null) {
    return GoRouter(routes: [
      GoRoute(path: homePath, builder: (context, _) => placeholderHome(context)),
    ]);
  }

  // Start from the current uid so the first frame is already the right screen.
  final auth = ValueNotifier<String?>(ref.read(authRepositoryProvider).currentUid);
  ref.listen(authStateProvider, (_, next) {
    if (next case AsyncData(:final value)) auth.value = value;
  });
  ref.onDispose(auth.dispose);

  return GoRouter(
    initialLocation: homePath,
    refreshListenable: auth,
    redirect: (context, state) {
      final signedIn = auth.value != null;
      final onAuthPage = state.matchedLocation == loginPath ||
          state.matchedLocation == signUpPath;
      if (!signedIn) return onAuthPage ? null : loginPath;
      return onAuthPage ? homePath : null;
    },
    routes: [
      GoRoute(path: loginPath, builder: (_, _) => const LoginScreen()),
      GoRoute(path: signUpPath, builder: (_, _) => const SignUpScreen()),
      ShellRoute(
        builder: (_, _, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: homePath,
            builder: (_, _) => const HomeScreen(),
            routes: [
              GoRoute(
                path: 'klinik/:id',
                builder: (_, state) =>
                    ClinicDetailScreen(clinicId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: petsPath,
            builder: (_, _) => const MyPetsScreen(),
            routes: [
              // Before ':id' so "ekle" is not read as a pet id.
              GoRoute(path: 'ekle', builder: (_, _) => const PetFormScreen()),
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    PetDetailScreen(petId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'duzenle',
                    builder: (_, state) =>
                        PetFormScreen(petId: state.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'devret',
                    builder: (_, state) =>
                        TransferScreen(petId: state.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: 'belge-yukle',
                    builder: (_, state) =>
                        HealthUploadScreen(petId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: matchPath,
            builder: (_, _) => const MatchScreen(),
            routes: [
              GoRoute(
                path: ':petId',
                builder: (_, state) =>
                    MatchPetScreen(petId: state.pathParameters['petId']!),
                routes: [
                  GoRoute(
                    path: 'gelen',
                    builder: (_, state) => MatchRequestsScreen(
                      petId: state.pathParameters['petId']!,
                      incoming: true,
                    ),
                  ),
                  GoRoute(
                    path: 'gonderilen',
                    builder: (_, state) => MatchRequestsScreen(
                      petId: state.pathParameters['petId']!,
                      incoming: false,
                    ),
                  ),
                  GoRoute(
                    path: 'hayvan/:otherId',
                    builder: (_, state) => MatchProfileScreen(
                      myPetId: state.pathParameters['petId']!,
                      otherPetId: state.pathParameters['otherId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: profilePath,
            builder: (_, _) => const ProfileScreen(),
            routes: [
              GoRoute(path: 'duzenle', builder: (_, _) => const ProfileEditScreen()),
              GoRoute(path: 'engellenenler', builder: (_, _) => const BlockedScreen()),
              GoRoute(path: 'spam', builder: (_, _) => const SpamScreen()),
              GoRoute(path: 'klinik', builder: (_, _) => const ClinicEditScreen()),
            ],
          ),
          GoRoute(path: notificationsPath, builder: (_, _) => const NotificationsScreen()),
          // Vet only: the three boxes on the vet's home page.
          GoRoute(
            path: '/belgeler/:box',
            builder: (_, state) => VetRecordsScreen(
              box: RecordBox.fromSlug(state.pathParameters['box']!),
            ),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => RecordDetailScreen(
                  recordId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
