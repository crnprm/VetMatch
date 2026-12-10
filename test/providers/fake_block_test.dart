import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/fake/fake_seed.dart';
import 'package:vetmatch/providers/fake_overrides.dart';
import 'package:vetmatch/providers/profile_providers.dart';
import 'package:vetmatch/providers/repository_providers.dart';

Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late ProviderContainer c;
  setUp(() async {
    c = ProviderContainer(overrides: fakeOverrides());
    await c.read(authRepositoryProvider).signIn(email: 'sahip1@vetmatch.test', password: fakePassword);
  });
  tearDown(() => c.dispose());

  test('the blocked list updates while it is open', () async {
    c.listen(blockedIdsProvider, (_, _) {});
    await settle();
    await c.read(blockRepositoryProvider).block('owner1', 'owner2');
    await settle();
    expect(c.read(blockedIdsProvider).value, {'owner2'});
  });

  test('the blocked list is current when it is opened again', () async {
    final sub = c.listen(blockedIdsProvider, (_, _) {});
    await settle();
    sub.close();
    await c.read(blockRepositoryProvider).block('owner1', 'owner2');
    await settle();
    c.listen(blockedIdsProvider, (_, _) {});
    await settle();
    expect(c.read(blockedIdsProvider).value, {'owner2'});
  });

  test('a block right after the list starts listening is not lost', () async {
    c.listen(blockedIdsProvider, (_, _) {});
    // No settle: the change lands before the fake stream has started waiting.
    await c.read(blockRepositoryProvider).block('owner1', 'owner2');
    await settle();
    expect(c.read(blockedIdsProvider).value, {'owner2'});
  });

  test('a list first read without listeners still sees later blocks', () async {
    // Created without a listener, so Riverpod pauses it straight away.
    c.read(blockedIdsProvider);
    await settle();
    await c.read(blockRepositoryProvider).block('owner1', 'owner2');
    await settle();
    c.listen(blockedIdsProvider, (_, _) {});
    await settle();
    expect(c.read(blockedIdsProvider).value, {'owner2'});
  });

  test('reject and block shows up in the blocked list', () async {
    c.listen(blockedIdsProvider, (_, _) {});
    await settle();
    await c.read(matchRepositoryProvider).rejectRequest('pet2_pet1', block: true);
    await settle();
    expect(c.read(blockedIdsProvider).value, {'owner2'});
  });
}
