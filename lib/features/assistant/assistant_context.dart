import '../../core/age.dart';
import '../../core/date_format.dart';
import '../../core/distance.dart';
import '../../data/models/breed_rule.dart';
import '../../data/models/clinic.dart';
import '../../data/models/health_record.dart';
import '../../data/models/pet.dart';
import '../../domain/eligibility.dart';
import '../../domain/test_clinics.dart';
import '../clinics/clinic_labels.dart';
import '../matching/eligibility_text.dart';
import '../pets/pet_labels.dart';

const _rules = '''
Sen VetMatch uygulamasının asistanısın ve hayvan sahiplerine yardım ediyorsun.
- Türkçe, kısa ve sade yanıt ver; kullanıcıya uygulamadaki gibi "sen" diye hitap et. Düz metin yaz: kalın yazı, başlık gibi Markdown işaretleri kullanma; liste gerekirse satırları "- " ile başlat.
- Sadece evcil hayvan bakımı, sağlığı, beslenmesi ve bu uygulamanın kullanımı hakkında konuş. Başka bir konu sorulursa bunun dışında kaldığını nazikçe söyle.
- Teşhis koyma, ilaç ya da doz önerme. Belirti sorulursa veterinere gitmeyi öner. Zehirlenme, nefes darlığı, şiddetli kanama, nöbet gibi acil durumlarda hemen en yakın 7/24 açık kliniğe gitmesini söyle.
- Kullanıcının hayvanları, testleri ve klinikler hakkında sadece aşağıdaki bilgilere dayan. Listede olmayan bir klinik, test, tarih ya da telefon uydurma; bilmiyorsan bilmediğini söyle.
- Uygulamada eşleştirme sadece eşleştirme kuralı olan ırklar içindir: hayvan kısırlaştırılmamış, yaşı sınırlar içinde ve ırkın zorunlu testleri veteriner onaylı ve süresi geçmemiş olmalı. Melezler, muhabbet kuşları ve palyaço balıkları eşleştirmeye kapalıdır.
- Sağlık belgesi hayvanın sayfasından yüklenir ve seçilen klinikteki veterinerin onayına gider. Onaylanan test, süresi dolana kadar geçerlidir.
- Uygulamadaki kişiler, hayvanlar ve klinikler kurgusaldır (ders projesi demosu).''';

/// System message for the assistant: how to behave, then everything it may
/// know, written out so the model needs no tools (ADR-002). [clinics] are
/// sorted nearest first; [records] are those of [pets].
String assistantInstructions({
  required String ownerName,
  required List<Pet> pets,
  required Map<String, BreedRule> rules,
  required List<HealthRecord> records,
  required List<({Clinic clinic, double meters})> clinics,
  required bool locationIsFallback,
  required DateTime now,
}) {
  final b = StringBuffer(_rules)
    ..writeln()
    ..writeln()
    ..writeln('Bugünün tarihi: ${formatDate(now)}')
    ..writeln('Kullanıcı: $ownerName')
    ..writeln();

  if (pets.isEmpty) {
    b.writeln('Kullanıcının kayıtlı hayvanı yok.');
  } else {
    b.writeln('Kullanıcının hayvanları:');
    for (final pet in pets) {
      _writePet(b, pet, rules[pet.breed], records, clinics, now);
    }
  }

  b
    ..writeln()
    ..writeln(locationIsFallback
        ? 'Klinikler (konum alınamadı; mesafeler Malatya merkezine göre, yakından uzağa):'
        : 'Klinikler (mesafeler kullanıcının konumuna göre, yakından uzağa):');
  for (final (:clinic, :meters) in clinics) {
    final species = [for (final s in clinic.species) speciesLabels[s]!].join(', ');
    final caps = [for (final c in clinic.capabilities) capabilityLabel(c)].join(', ');
    b.writeln('- ${clinic.name} | ${formatDistance(meters)} | Baktığı türler: $species'
        '${caps.isEmpty ? '' : ' | İmkânlar: $caps'}'
        ' | Google puanı: ${formatRating(clinic.googleRating)}'
        ' | Adres: ${clinic.address} | Telefon: ${clinic.phone}'
        ' | Çalışma saatleri: ${clinic.workingHours.join('; ')}');
  }
  return b.toString();
}

void _writePet(
  StringBuffer b,
  Pet pet,
  BreedRule? rule,
  List<HealthRecord> records,
  List<({Clinic clinic, double meters})> clinics,
  DateTime now,
) {
  b.writeln('- ${pet.name} (${speciesLabels[pet.species]}, ${breedLabel(pet.breed)}, '
      '${sexLabels[pet.sex]}, ${formatAge(pet.birthDate, now)}'
      '${noChipSpecies.contains(pet.species) ? '' : pet.neutered ? ', kısırlaştırılmış' : ', kısırlaştırılmamış'})');
  final mine = [for (final r in records) if (r.petId == pet.id) r];
  final problems = eligibilityProblems(pet: pet, rule: rule, records: mine, now: now);
  b.writeln(problems.isEmpty
      ? '  Eşleşmeye uygun.'
      : '  Eşleşmeye uygun değil: ${[for (final p in problems) eligibilityProblemText(pet, p)].join('; ')}.');
  if (rule == null) return;

  final open = {
    for (final p in problems)
      if (p case MissingTest(:final testType) || ExpiredTest(:final testType)) testType,
    for (final p in problems)
      if (p case PendingTest(:final testType)) testType,
  };
  final valid = [
    for (final t in rule.requiredTests)
      if (!open.contains(t.testType))
        '${testLabel(t.testType)} (${formatDate(_lastValidUntil(mine, t.testType)!)} tarihine kadar)',
  ];
  if (valid.isNotEmpty) b.writeln('  Geçerli testler: ${valid.join('; ')}.');

  for (final p in problems) {
    if (p case PendingTest(:final testType)) {
      b.writeln('  ${testLabel(testType)} belgesi yüklendi ve veterinerin onayını bekliyor; '
          'tekrar yüklemesi gerekmez, onaylanınca bu test tamamlanır.');
    }
    if (p case MissingTest(:final testType) || ExpiredTest(:final testType)) {
      final able = [
        for (final (:clinic, :meters) in clinics)
          if (canDoTest(clinic, pet.species, testType)) '${clinic.name} (${formatDistance(meters)})',
      ];
      b.writeln(able.isEmpty
          ? '  ${testLabel(testType)} testini yapabilen klinik listede yok.'
          : '  ${testLabel(testType)} testini yapabilen en yakın klinikler: ${able.take(3).join(', ')}.');
    }
  }
}

DateTime? _lastValidUntil(List<HealthRecord> records, String testType) {
  DateTime? last;
  for (final r in records) {
    if (r.testType == testType && r.status == HealthStatus.approved && r.validUntil != null) {
      if (last == null || r.validUntil!.isAfter(last)) last = r.validUntil;
    }
  }
  return last;
}
