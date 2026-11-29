import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/fake/fake_seed.dart';
import 'package:vetmatch/data/models/match_request.dart';
import 'package:vetmatch/providers/fake_overrides.dart';
import 'package:vetmatch/providers/match_providers.dart';
import 'package:vetmatch/providers/repository_providers.dart';

// Smoke test of the fake wiring that screens will use with USE_FAKE=true.
void main() {
  late ProviderContainer c;
  setUp(() => c = ProviderContainer(overrides: fakeOverrides()));
  tearDown(() => c.dispose());

  test('seeded clinics are visible', () async {
    final clinics = await c.read(clinicRepositoryProvider).watchClinics().first;
    expect(clinics, isNotEmpty);
  });

  test('accepting a request reveals the phone to the other side', () async {
    await c.read(authRepositoryProvider).signIn(email: 'sahip1@vetmatch.test', password: fakePassword);
    final users = c.read(userRepositoryProvider);
    expect(await users.getContact('owner2'), isNull);

    final match = c.read(matchRepositoryProvider);
    final incoming = await match.watchIncoming('owner1').first;
    await match.acceptRequest(incoming.single.id);

    expect(await users.getContact('owner2'), isNotNull);
  });

  test('blocking cancels pending requests and hides the phone again', () async {
    await c.read(authRepositoryProvider).signIn(email: 'sahip1@vetmatch.test', password: fakePassword);
    final match = c.read(matchRepositoryProvider);
    await match.rejectRequest('pet2_pet1', block: true);

    final blocked = await c.read(blockRepositoryProvider).watchBlocked('owner1').first;
    expect(blocked, {'owner2'});
    final incoming = await match.watchIncoming('owner1').first;
    expect(incoming.single.status, MatchStatus.rejected);
    expect(await c.read(userRepositoryProvider).getContact('owner2'), isNull);
  });

  test('a vet sees every record sent to them, decided ones included', () async {
    final health = c.read(healthRepositoryProvider);
    expect(
      {for (final r in await health.watchRecordsOfVet('vet2').first) r.id},
      {'record3', 'record4'},
    );
    await health.rejectRecord('record4', reason: 'Rapor okunmuyor');
    final pending = await health.watchPendingRecordsOfVet('vet2').first;
    expect(pending, isEmpty);
  });

  test('a vet updates the clinic details and photo', () async {
    final clinics = c.read(clinicRepositoryProvider);
    await clinics.updateClinicInfo(
      'clinic2',
      address: 'Yeni adres 1, Malatya',
      phone: '0422 111 11 11',
      workingHours: ['Her gün: 08:00–20:00'],
    );
    final clinic = (await clinics.getClinic('clinic2'))!;
    expect(clinic.phone, '0422 111 11 11');
    expect(clinic.workingHours, ['Her gün: 08:00–20:00']);
    expect(clinic.googleRating, 4.3);

    await clinics.setClinicPhoto('clinic2', 'abc');
    expect((await clinics.watchClinicPhoto('clinic2').first)?.imageBase64, 'abc');
  });

  test('Pamuk sees Duman as a candidate, Zeytin sees nobody', () async {
    await c.read(authRepositoryProvider).signIn(email: 'sahip1@vetmatch.test', password: fakePassword);
    c.listen(candidatesProvider('pet1'), (_, _) {});
    c.listen(candidatesProvider('pet4'), (_, _) {});
    // Let the streams behind the provider deliver.
    for (var i = 0; i < 20 && c.read(candidatesProvider('pet1')).isEmpty; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect([for (final p in c.read(candidatesProvider('pet1'))) p.id], ['pet2']);
    expect(c.read(candidatesProvider('pet4')), isEmpty);
  });
}
