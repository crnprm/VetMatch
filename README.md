# VetMatch

[Türkçe](#türkçe) · [English](#english)

<a id="türkçe"></a>

## Türkçe

VetMatch, yakındaki veteriner kliniklerini bulmaya ve sağlık testleri veteriner tarafından onaylanmış hayvanları çiftleştirme için eşleştirmeye yarayan bir Android uygulamasıdır. Flutter ve Firebase ile geliştirildi. Hayvan sahipleri için MrrBot adlı bir sohbet asistanı da içerir.

Geliştirenler: Toprak Budunoğlu(02230202066) Ceren Parmaksız(02230202070)

(Mevcut uygulamadaki klinik, veteriner, hayvan ve sağlık raporu verilerinin tamamı kurgusaldır; gerçek bir klinik ya da kişi adı kullanılmamıştır.)

### Kurulum ve çalıştırma

Flutter (Dart 3), Firebase CLI ve Node.js gereklidir. Demo, Android emülatöründe Firebase Emulator Suite'e bağlı olarak çalıştırılır:

```sh
firebase emulators:start --import ./emulator-data
flutter run --dart-define=USE_EMULATOR=true --dart-define-from-file=secrets.json
```

OpenRouter anahtarını içerdiği için `secrets.json` depoya eklenmedi. Bu dosyanın hazırlanışı ve demo hesaplarının listesi için [`docs/KURULUM.md`](docs/KURULUM.md) dosyasına bakılabilir. Tüm hesapların şifresi `test1234`'tür. Emülatör verisi 6 hayvan sahibi, 12 veteriner, 12 klinik ve 18 hayvandan oluşur ve `tools/seed/` altındaki Node.js script'i tarafından yazılır.

Uygulama Firebase'e hiç bağlanmadan da açılabilir:

```sh
flutter run --dart-define=USE_FAKE=true
```

Bu modda bütün işlemler bellekteki sahte veri üzerinden yürür. Arayüz geliştirmesi ilk haftalarda, Firebase katmanı tamamlanmadan bu mod sayesinde başlatılabildi. Web derlemesi de çalışmakla birlikte yalnızca geliştirme sırasında hızlı kontrol amacıyla kullanıldı.

### Özellikler

#### Veteriner bulma

Klinikler harita ve liste üzerinde yakından uzağa doğru sıralanır. Baktıkları türlere (kedi, köpek, tavşan, kuş, balık) ve sundukları imkânlara göre süzülebilirler: ekokardiyografi, röntgen, göz muayenesi, egzotik hayvan muayenesi, 7/24 acil vb. Detay sayfasında adres, telefon, çalışma saatleri ve fotoğraf yer alır. Her kullanıcı bir kliniğe yalnızca bir kez puan verip yorum yazabilir. Veteriner hesapları ise bağlı oldukları kliniğin adres, telefon, çalışma saati ve fotoğraf bilgilerini güncelleyebilir.

#### Eşleştirme

Bir hayvanın aday olabilmesi için ırkının gerektirdiği testlerin tamamı onaylanmış ve hiçbirinin geçerlilik süresi dolmamış olmalıdır. Bunun yanında hayvanın aktif ve kısırlaştırılmamış olması, yaşının da ırk için belirlenen aralıkta bulunması gerekir. Kural tanımlanan dört ırk şunlardır:

| Irk | Gerekli testler | Yaş |
|---|---|---|
| Sfenks (kedi) | HCM taraması (ekokardiyografi) | 12–84 ay |
| British Shorthair (kedi) | HCM taraması, PKD1 DNA testi | 12–84 ay |
| Golden Retriever (köpek) | Kalça ve dirsek skorlaması, göz muayenesi | 24–96 ay |
| Hollanda Lop (tavşan) | Diş ve çene muayenesi | 6–36 ay |

Testler UFAW, Langford, UC Davis VGL, RSPCA ve BSAVA kaynakları esas alınarak seçildi. Geçerlilik süreleri ve yaş aralıkları ise demo amacıyla belirlenmiş değerlerdir (ayrıntılar `PLAN.md`'de).

Melez hayvanlar, muhabbet kuşları ve palyaço balıkları eşleştirmeye dahil edilmez; bu hayvanların sahipleri uygulamayı veteriner bulmak için kullanabilir. Kuş ve balık kayıtlarında çip numarası ve kısırlaştırma bilgisi de istenmez.

Uygun olmayan bir hayvan için nedenler tek tek listelenir ("Eksik test: …", "Kısırlaştırılmış" gibi). Bir testin süresi dolduğunda hayvan aday listesinden otomatik olarak çıkar.

Aday listesinde aynı ırktan, karşı cinsten ve uygun durumdaki hayvanlar gösterilir; liste il ve ilçeye göre süzülebilir. Kullanıcının engellediği kişilere ait hayvanlar listede yer almaz. Telefon numaraları yalnızca istek kabul edildikten sonra görünür hâle gelir. Aynı anda, girilmişse açık adres ile arama ve WhatsApp düğmeleri de erişilebilir olur.

#### Diğer

- Hayvan profili: tür, ırk, cinsiyet, doğum tarihi, kısırlaştırma durumu, 15 haneli çip numarası ve fotoğraf.
- Hayvan kaydının kaldırılması ve sahiplik devri. Devir işleminde yeni sahibin profilindeki paylaşım kodu (`VM-A1B2` gibi) kullanılır, böylece e-posta adreslerinin paylaşılmasına gerek kalmaz.
- Uygulama içi bildirimler (gelen istek, kabul, belge onayı vb.). Okunan ve silinen bildirimler telefonda değil, kullanıcı hesabında tutulur.
- Açık ve koyu tema. Açık tema calico kedi, koyu tema siyah kedi üzerine tasarlandı; tercih telefonda saklanır.

### MrrBot

MrrBot, alt menüden açılan ve yalnızca hayvan sahiplerine görünen bir sohbet ekranıdır. "Kedimin hangi testi eksik?", "Hangi kliniğe götürebilirim?" gibi sorular uygulamadaki veriler temel alınarak yanıtlanır. Karakter bir kedi olarak çizildi: açık temada calico, koyu temada mavi gözlü bir albino.

İstekler telefondan doğrudan OpenRouter üzerindeki ücretsiz bir dil modeline gönderilir. Ücretsiz modeller zaman zaman kaldırılıp yerlerine yenileri geldiğinden model adı kodda tek bir sabit olarak tutuldu.

Modelin veritabanına erişimi yoktur. Her soruda uygulama bir sistem mesajı hazırlar. Bu mesajda kullanıcının hayvanları, her birinin uygunluk durumu ve nedenleri, geçerli testler, eksik testleri yapabilen en yakın klinikler ve klinik listesi bulunur. Uygunluk hesabı modele bırakılmaz, uygulamanın hesapladığı sonuç hazır olarak verilir. Dil modelleri tarih hesaplarında sıkça hata yaptığı için bu tercih bilinçli olarak yapıldı.

Modele yalnızca giriş yapmış kullanıcının kendi hayvanları ve herkese açık klinik bilgileri gönderilir; telefon numaraları, adresler ve diğer kullanıcılara ait veriler gönderilmez. Sohbet geçmişi veritabanına kaydedilmez ve uygulama kapatıldığında silinir.

Sistem mesajında modelden kısa ve Türkçe yanıt vermesi, evcil hayvanlar dışındaki konulara girmemesi istenir. Model teşhis koymaz, ilaç ya da doz önermez. Acil bir durum anlatıldığında kullanıcıyı 7/24 açık bir kliniğe yönlendirir. Listede bulunmayan bir klinik ya da test uydurmaması da kurallar arasındadır.

### Mimari

Sunucu tarafında kod bulunmamaktadır; Cloud Functions ve Firebase Storage kullanılmadı. İş mantığı telefonda çalışır, yetki kontrolü ise Firestore güvenlik kurallarıyla sağlanır. Mesafe ve uygunluk da telefonda hesaplanır. "Süresi doldu" durumu veritabanına yazılmaz, her seferinde `validUntil` tarihinden türetilir. Bu sayede süresi dolan kayıtları güncellemek için zamanlanmış bir göreve ihtiyaç duyulmaz.

| Katman | Kullanılan teknoloji |
|---|---|
| Arayüz | Flutter (Dart 3) |
| Durum yönetimi | Riverpod (kod üretimi olmadan, elle yazılmış provider'lar) |
| Yönlendirme | go_router |
| Kimlik doğrulama | Firebase Auth (e-posta ve şifre) |
| Veritabanı | Cloud Firestore |
| Belgeler ve fotoğraflar | Firestore'da sıkıştırılmış base64 görsel (ADR-001) |
| Harita ve konum | flutter_map (OpenStreetMap), geolocator |
| MrrBot | OpenRouter, http paketi ile (ADR-002) |
| Arama ve WhatsApp | url_launcher |
| Geliştirme ortamı | Firebase Emulator Suite, Node.js seed script'i |

```
lib/
  core/          emülatör bağlantısı, tema, yardımcılar (mesafe, tarih, yaş)
  data/
    models/        veri sınıfları (elle yazılmış fromMap / toMap)
    repositories/  soyut arayüzler
    firebase/      Firestore ve Auth implementasyonları
    fake/          bellek içi sahte implementasyonlar
    openrouter/    MrrBot bağlantısı
  domain/        saf Dart iş mantığı: uygunluk, istek kuralları, testi yapabilen klinik
  providers/     Riverpod provider'ları
  features/      ekranlar (auth, home, clinics, pets, health, matching, transfer, vet, profile, notifications, assistant)
firestore.rules  güvenlik kuralları
firestore-tests/ kural testleri
tools/seed/      emülatöre demo verisi yazan script
```

Ekranlar Firebase'e doğrudan erişmez; akış ekran → provider → repository arayüzü → Firebase ya da sahte implementasyon şeklindedir. `USE_FAKE` modu bu yapı sayesinde mümkündür. `lib/domain/` altındaki kurallar Flutter'dan ve Firebase'den bağımsızdır ve testleri saf Dart testleri olarak yazıldı.

Görsellerin Firebase Storage yerine Firestore'da tutulmasının nedeni, Storage'ın yeni projelerde kredi kartı tanımlanmasını şart koşmasıdır (ADR-001). Bu tercihin bir sınırlaması vardır: Firestore'da tek bir belge 1 MiB'ı aşamaz. Bu yüzden görseller en fazla 1280 piksel genişliğe sıkıştırılır, 900 KB'ı aşan yüklemeler de reddedilir.

### Akışlar

Akışlar, kullanıcının hata yapabileceği varsayımıyla tasarlandı. Yanlış kliniğe gönderilen bir belge geri çekilebilir, iptal edilen bir istek yeniden gönderilebilir.

**Sağlık belgesi** · `beklemede → onaylandı | reddedildi | geri çekildi`

Hayvan sahibi belgenin fotoğrafını seçer, ardından testi ve onaylayacak klinik ile veterineri belirler. Listede yalnızca veterineri bulunan klinikler gösterilir. Veteriner belgeyi onaylar ya da kısa bir gerekçe yazarak reddeder; sahip bu gerekçeyi görüp belgeyi yeniden yükleyebilir. Onaylanan belge, `validUntil` tarihi geçtiğinde süresi dolmuş sayılır.

**Eşleşme isteği** · `beklemede → kabul edildi | reddedildi | geri çekildi | iptal edildi`

Bir istek kabul edildiğinde, aynı batch içinde iki kullanıcı arasında bir `contactShares` kaydı oluşturulur. Telefon numaralarını karşılıklı olarak görünür kılan bu kayıttır. Reddedilen bir istek aynı hayvan çiftine 30 gün boyunca yeniden gönderilemez, ancak reddeden taraf bu süreyi erken kaldırabilir. "Reddet ve engelle" seçeneği de mevcuttur.

Spam için iki eşik tanımlandı: aynı hayvana 3 dakika içinde 5 istek ya da aynı kişinin hayvanlarına 10 dakika içinde 15 istek. Bu eşiklerden birini aşan kişi alıcının spam kutusuna düşer. Alıcı bu kişiyi "spam değil" olarak işaretleyebilir veya engelleyebilir; gönderen bu işlemlerin hiçbirini görmez. Engelleme, bekleyen istekleri iptal eder ve iletişim paylaşımını siler.

**Hayvan kaydının kaldırılması** · Hayvan kaydı silinmez, pasif duruma getirilir ve bekleyen istekleri aynı batch içinde iptal edilir. Böylece geçmiş sağlık kayıtları ve istekler korunur.

**Sahiplik devri** · Eski sahip, yeni sahibin paylaşım kodunu kullanarak bir devir isteği gönderir; yeni sahip bu isteği kendi hesabından kabul eder. Kabulün ardından hayvan, sağlık kayıtları ve belgeleri yeni sahibe geçer, bekleyen eşleşme istekleri de iptal edilir. Ekranda da belirtildiği üzere, uygulama içindeki devir PETVET'teki yasal sahiplik bildiriminin yerine geçmez.

### Veri modeli

| Koleksiyon | İçerik |
|---|---|
| `users` | rol, ad, paylaşım kodu, il ve ilçe; veterinerler için bağlı olduğu klinik |
| `users/{uid}/private/contact` | telefon, isteğe bağlı açık adres |
| `users/{uid}/private/blocks` | engellenen kullanıcılar (yalnızca sahibi görebilir) |
| `users/{uid}/private/notifications` | okunan ve silinen bildirimler |
| `users/{uid}/spamSenders` | spam kutusundaki kişiler |
| `clinics`, `clinics/{id}/reviews` | ad, konum, bakılan türler, imkânlar, adres, telefon, çalışma saatleri, puan; yorumlar (kişi başına bir) |
| `pets` | sahip, tür, ırk, cinsiyet, doğum tarihi, kısırlaştırma, çip no, aktiflik durumu |
| `healthRecords` | hayvan, test, veteriner, klinik, durum, red gerekçesi, onay ve geçerlilik tarihi |
| `healthDocuments` | belgenin görseli (yalnızca sahip ve veteriner okuyabilir) |
| `breedRules` | ırk, gerekli testler ve geçerlilik süreleri, yaş aralığı |
| `matchRequests` | gönderen ve alan hayvan, sahipler, durum, spam sayacı |
| `requestStats` | bir kullanıcının diğerine gönderdiği istek sayısı |
| `contactShares` | birbirinin telefonunu görebilen iki kullanıcı |
| `transferRequests` | devredilen hayvan, eski ve yeni sahip, durum |
| `userPhotos`, `petPhotos`, `clinicPhotos` | sıkıştırılmış fotoğraflar |

Görseller, kayıt listeleri yüklenirken her seferinde indirilmemeleri için ayrı koleksiyonlarda tutulur. Alanların tam listesi `PLAN.md`'de bulunabilir.

### Güvenlik kuralları

Sunucu kodu olmadığından yetki kontrolünün tamamı `firestore.rules` dosyasında yapılır. Başlıca kurallar şunlardır:

- Sağlık belgesinin görselini yalnızca hayvanın sahibi ve seçilen veteriner okuyabilir. Belge yalnızca ilgili kliniğe bağlı bir veteriner tarafından onaylanabilir.
- `private/contact` belgesi, başka bir kullanıcı tarafından ancak iki kullanıcı arasında kabul edilmiş bir istek varsa okunabilir.
- İstek oluşturulurken hayvanların aynı ırktan ve karşı cinsten olduğu, taraflar arasında engel bulunmadığı, spam sayacının doğru artırıldığı ve 30 gün kuralı denetlenir.
- Engel listesi yalnızca sahibine görünür. Engellenmiş bir kullanıcı istek göndermeye çalıştığında yalnızca genel bir "İstek gönderilemedi" mesajı alır.
- Kullanıcılar kendi rollerini değiştiremez, dolayısıyla kendilerini veteriner yapamaz. `breedRules` ve klinik kayıtları istemciden yazılamaz.

### Testler

```sh
flutter test
```

Bu komut 103 testi çalıştırır. Testler `lib/domain/` altındaki uygunluk ve istek kurallarını, test–klinik eşleştirmesini, modellerin `toMap`/`fromMap` dönüşümlerini, MrrBot'un sistem mesajını ve bağlantısını (sahte bir sunucu yanıtıyla) ve sahte veri üzerindeki provider akışlarını kapsar.

Bunlara ek olarak `firestore-tests/` altında 58 güvenlik kuralı testi bulunur. Bu testler `@firebase/rules-unit-testing` ile Firestore emülatörüne karşı çalışır; istek gönderme, kabul, spam, engelleme, belge onayı, devir ve uygulamanın çalıştırdığı liste sorguları test edilir.

Kural ve uygunluk mantığında testler koddan önce yazıldı. Ekranlar Android emülatöründe ve Chrome'da elle test edildi. MrrBot ise gerçek bir modelle; eksik testler, uygun klinik, acil bir belirti ve konu dışı bir soru üzerinden denendi.

### Bilinen sınırlamalar

- OpenRouter anahtarı depoda yer almasa da APK'nın içine gömülüdür ve çıkarılabilir. Bu nedenle yalnızca bu projeye ayrılmış, harcama sınırı tanımlanmış ayrı bir anahtar kullanılmaktadır.
- Veteriner hesapları seed script'i ile oluşturulur, gerçek bir veteriner doğrulaması yapılmaz.
- Push bildirimi desteklenmez; bildirimler yalnızca uygulama içinde görüntülenir.
- MrrBot ücretsiz bir modele bağlıdır. Model kaldırıldığında koddaki sabitin güncellenmesi gerekir.
- Ödeme, reklam, PETVET entegrasyonu ve gerçek klinik verisi kapsam dışındadır.

### İlk rapordan bu yana yapılan değişiklikler

İlk rapor 6 Kasım 2026'da hazırlandı. Geliştirme sürecinde değişen kararlar aşağıdaki tabloda yer almaktadır.

| Konu | İlk rapor | Son durum |
|---|---|---|
| Dosya depolama | Firebase Storage | Firestore'da base64 görsel (ADR-001) |
| Durum yönetimi | Belirtilmemişti | Riverpod |
| Köpek ırkı | "Bir köpek ırkı" | Golden Retriever |
| Türler ve ırklar | Kedi ve köpek, iki ırk | Beş tür, kuralı tanımlı dört ırk; kuş ve balık yalnızca veteriner bulma için |
| Telefon gizliliği | `users` belgesinde | Ayrı ve gizli bir belgede, yalnızca kabul edilmiş istekle okunabilir |
| Reddedilen istek | Belirtilmemişti | 30 gün bekleme süresi, alıcı erken izin verebilir |
| İstek spam'i | Yoktu | Sayaç ve spam kutusu |
| Devirde alıcı | Belirtilmemişti | Paylaşım kodu (e-posta adresleri gizli kalsın diye) |
| Yapay zeka | Yoktu | MrrBot (ADR-002) |
| Geliştirme ortamı | Belirtilmemişti | Firebase Emulator Suite ve seed script'i |

### İş bölümü

İlk raporda iş, veteriner bulma ve eşleştirme olarak ikiye ayrılmıştı. Uygulamada ise bölüm katmanlara göre yapıldı.

**Toprak Budunoğlu:** proje iskeleti ve kurulum rehberi, veri modelleri, repository arayüzleri ve sahte veri katmanı, Firebase implementasyonları, güvenlik kuralları ve testleri, uygunluk ve istek kuralları, seed script'i, yeni türler ve ırk kuralları, koyu tema, MrrBot'un model bağlantısı.

**Ceren Parmaksız:** ekranların tamamı (giriş ve kayıt, harita ve klinikler, yorumlar, hayvan profili, belge yükleme, veteriner ekranları, profil, eşleşme, bildirimler, devir), calico tema, MrrBot'un sohbet ekranı ve karakteri, demo verisinin genişletilmesi (yeni hayvanlar, vet4–vet12, fotoğraflar), Android'deki hata düzeltmeleri.

Her iş ayrı bir dalda geliştirildi ve pull request ile `main` dalına birleştirildi. Kararların gerekçeleri `PLAN.md` ve `docs/adr/` altında kayıtlıdır.

---

<a id="english"></a>

## English

VetMatch is an Android application for finding nearby veterinary clinics and for matching animals for breeding once a vet has approved their health tests. It was built with Flutter and Firebase and also includes a chat assistant for pet owners called MrrBot.

Authors: Toprak Budunoğlu, Ceren Parmaksız

All clinics, vets, animals and health reports in the application are fictional. No real clinic or person names are used.

### Setup and running

Flutter (Dart 3), the Firebase CLI and Node.js are required. The demo runs on the Android emulator against the Firebase Emulator Suite:

```sh
firebase emulators:start --import ./emulator-data
flutter run --dart-define=USE_EMULATOR=true --dart-define-from-file=secrets.json
```

`secrets.json` is not committed, since it contains the OpenRouter key. Instructions for creating it, along with the list of demo accounts, can be found in [`docs/KURULUM.md`](docs/KURULUM.md) (Turkish). The password for every account is `test1234`. The emulator data consists of 6 owners, 12 vets, 12 clinics and 18 pets, and is written by the Node.js script in `tools/seed/`.

The application can also be started without connecting to Firebase:

```sh
flutter run --dart-define=USE_FAKE=true
```

In this mode everything runs on in-memory fake data. This allowed UI development to begin in the first weeks, before the Firebase layer was complete. A web build is also available but was used only for quick checks during development.

### Features

#### Finding a vet

Clinics are shown on a map and in a list, sorted by distance. They can be filtered by the species they treat (cat, dog, rabbit, bird, fish) and by their capabilities: echocardiography, X-ray, eye examination, exotic animal examination, 24/7 emergency care and so on. Each clinic's detail page lists its address, phone number, opening hours and a photo. Every user may rate and review a clinic once. Vet accounts can update their own clinic's address, phone number, hours and photo.

#### Matching

To become a breeding candidate, a pet must have every test required for its breed approved and still valid. The pet must also be active and not neutered, and its age must fall within the range set for its breed. Rules are defined for four breeds:

| Breed | Required tests | Age |
|---|---|---|
| Sphynx (cat) | HCM screening (echocardiography) | 12–84 months |
| British Shorthair (cat) | HCM screening, PKD1 DNA test | 12–84 months |
| Golden Retriever (dog) | Hip and elbow scoring, eye examination | 24–96 months |
| Holland Lop (rabbit) | Dental and jaw examination | 6–36 months |

The tests were selected based on UFAW, Langford, UC Davis VGL, RSPCA and BSAVA sources. The validity periods and age ranges are values chosen for the demo (details in `PLAN.md`).

Mixed breeds, budgies and clownfish are excluded from matching; their owners can use the application to find vets. Microchip numbers and neutering status are not requested for birds and fish.

When a pet is not eligible, each reason is listed separately (for example "Missing test: …" or "Neutered"). When a test expires, the pet is automatically removed from the candidate list. Hocam yorulmadınız mı?

The candidate list shows eligible pets of the same breed and the opposite sex, and it can be filtered by province and district. Pets belonging to blocked users are not shown. Phone numbers become visible only after a request is accepted, together with the street address if one was provided and buttons for calling and WhatsApp.

#### Other features

- Pet profiles: species, breed, sex, date of birth, neutered status, 15-digit microchip number and photo.
- Removing a pet and transferring ownership. Transfers use the short share code on the new owner's profile (for example `VM-A1B2`), so email addresses do not need to be shared.
- In-app notifications (incoming requests, acceptances, document approvals, etc.). Read and deleted notifications are stored on the user's account rather than on the phone.
- Light and dark themes, designed around a calico cat and a black cat respectively. The selection is saved on the device.

### MrrBot

MrrBot is a chat screen opened from the bottom bar and available only to pet owners. Questions such as "Which tests is my cat missing?" or "Which clinic can I take her to?" are answered using the application's own data. The character is drawn as a cat: calico in the light theme and a blue-eyed albino in the dark theme.

Requests are sent directly from the phone to a free language model on OpenRouter. Since free models are occasionally withdrawn and replaced, the model name is kept as a single constant in the code.

The model has no access to the database. For each question the application prepares a system message containing the user's pets, the eligibility status of each pet and the reasons behind it, valid tests, the nearest clinics able to perform the missing tests, and the clinic list. Eligibility is not calculated by the model; the result computed by the application is passed in directly. This was a deliberate choice, as language models frequently make mistakes with date arithmetic.

Only the signed-in user's own pets and public clinic information are sent to the model. Phone numbers, addresses and other users' data are not. Chat history is not saved to the database and is cleared when the application is closed.

The system message instructs the model to reply briefly in Turkish and to stay on the subject of pets. The model does not diagnose and does not suggest medicines or doses. If an emergency is described, it directs the user to a 24/7 clinic. It is also not permitted to invent clinics or tests that are not in its list.

### Architecture

There is no server-side code, and neither Cloud Functions nor Firebase Storage was used. Business logic runs on the phone, while authorization is enforced by the Firestore security rules. Distance and eligibility are also computed on the device. The "expired" state is never written to the database; it is derived from `validUntil` each time, which removes the need for a scheduled task to update expired records.

| Layer | Technology |
|---|---|
| UI | Flutter (Dart 3) |
| State management | Riverpod (hand-written providers, no code generation) |
| Routing | go_router |
| Authentication | Firebase Auth (email and password) |
| Database | Cloud Firestore |
| Documents and photos | Compressed base64 images in Firestore (ADR-001) |
| Map and location | flutter_map (OpenStreetMap), geolocator |
| MrrBot | OpenRouter, via the http package (ADR-002) |
| Calls and WhatsApp | url_launcher |
| Development environment | Firebase Emulator Suite, Node.js seed script |

```
lib/
  core/          emulator connection, theme, helpers (distance, dates, age)
  data/
    models/        data classes (hand-written fromMap / toMap)
    repositories/  abstract interfaces
    firebase/      Firestore and Auth implementations
    fake/          in-memory fake implementations
    openrouter/    MrrBot connection
  domain/        pure Dart business logic: eligibility, request rules, which clinic can perform a test
  providers/     Riverpod providers
  features/      screens (auth, home, clinics, pets, health, matching, transfer, vet, profile, notifications, assistant)
firestore.rules  security rules
firestore-tests/ rules tests
tools/seed/      script that writes demo data to the emulator
```

Screens never access Firebase directly. The flow is screen → provider → repository interface → Firebase or fake implementation, and this structure is what makes the `USE_FAKE` mode possible. The rules in `lib/domain/` are independent of both Flutter and Firebase, and their tests were written as plain Dart tests.

Images are stored in Firestore rather than Firebase Storage because Storage requires a billing card for new projects (ADR-001). This choice comes with a limitation: a single Firestore document cannot exceed 1 MiB. Images are therefore compressed to a maximum width of 1280 px, and uploads larger than 900 KB are rejected.

### Flows

The flows were designed on the assumption that users will make mistakes. A document sent to the wrong clinic can be withdrawn, and a cancelled request can be sent again.

**Health document** · `pending → approved | rejected | withdrawn`

The owner selects a photo of the document, then chooses the test and the clinic and vet who will approve it. Only clinics with at least one vet are listed. The vet either approves the document or rejects it with a short reason, which the owner can read before uploading again. An approved document is considered expired once its `validUntil` date has passed.

**Match request** · `pending → accepted | rejected | withdrawn | cancelled`

When a request is accepted, a `contactShares` record for the two users is created in the same batch. This record is what makes their phone numbers visible to each other. A rejected request cannot be resent for the same pair of pets for 30 days, although the person who rejected it may lift this restriction early. A "reject and block" option is also available.

Two spam thresholds are defined: 5 requests to the same pet within 3 minutes, or 15 requests to the same person's pets within 10 minutes. A user who exceeds either threshold is moved to the recipient's spam box. The recipient can mark the sender as "not spam" or block them, and the sender is not informed of either action. Blocking cancels pending requests and deletes the contact share.

**Removing a pet** · The pet record is not deleted. It is set to inactive and its pending requests are cancelled in the same batch, so past health records and requests remain intact.

**Ownership transfer** · The current owner sends a transfer request using the new owner's share code, and the new owner accepts it from their own account. Once accepted, the pet, its health records and documents are moved to the new owner and pending match requests are cancelled. As noted on the screen, an in-app transfer does not replace the legal change-of-owner notification in PETVET.

### Data model

| Collection | Contents |
|---|---|
| `users` | role, name, share code, province and district; the associated clinic for vets |
| `users/{uid}/private/contact` | phone number, optional street address |
| `users/{uid}/private/blocks` | blocked users (visible only to the owner) |
| `users/{uid}/private/notifications` | read and deleted notifications |
| `users/{uid}/spamSenders` | users in the spam box |
| `clinics`, `clinics/{id}/reviews` | name, location, species treated, capabilities, address, phone, hours, rating; reviews (one per user) |
| `pets` | owner, species, breed, sex, date of birth, neutered, microchip number, active status |
| `healthRecords` | pet, test, vet, clinic, status, rejection reason, approval and expiry dates |
| `healthDocuments` | document image (readable only by the owner and the vet) |
| `breedRules` | breed, required tests and their validity periods, age range |
| `matchRequests` | sending and receiving pets, owners, status, spam counter |
| `requestStats` | number of requests one user has sent to another |
| `contactShares` | the two users who can see each other's phone number |
| `transferRequests` | the pet, previous and new owner, status |
| `userPhotos`, `petPhotos`, `clinicPhotos` | compressed photos |

Images are kept in separate collections so that they are not downloaded every time a list of records is loaded. The complete field list is available in `PLAN.md`.

### Security rules

Because there is no server code, all authorization is handled in `firestore.rules`. The main rules are as follows:

- A health document image can be read only by the pet's owner and the selected vet, and only a vet belonging to that clinic can approve it.
- A user's `private/contact` document can be read by another user only if an accepted request exists between them.
- When a request is created, the rules verify that the pets are of the same breed and opposite sex, that no block exists between the users, that the spam counter is incremented correctly, and that the 30-day rule is respected.
- The block list is visible only to its owner. A blocked user who attempts to send a request receives only a generic "Request could not be sent" message.
- Users cannot change their own role and therefore cannot make themselves vets. `breedRules` and clinic records cannot be written from the client.

### Tests

```sh
flutter test
```

This command runs 103 tests covering the eligibility and request rules in `lib/domain/`, matching tests to clinics, `toMap`/`fromMap` round trips for the models, MrrBot's system message and connection (against a fake server response), and provider flows on fake data.

In addition, `firestore-tests/` contains 58 security rules tests written with `@firebase/rules-unit-testing` and run against the Firestore emulator. They cover sending, accepting, spam, blocking, document approval, transfers and the list queries the application performs.

For the rules and eligibility logic, tests were written before the implementation. Screens were tested manually on the Android emulator and in Chrome. MrrBot was tested with a real model using sample questions about missing tests, a suitable clinic, an emergency symptom and an off-topic subject.

### Known limitations

- Although the OpenRouter key is not committed, it is embedded in the APK and can be extracted. For this reason a separate key dedicated to this project, with a spending limit, is used.
- Vet accounts are created by the seed script; there is no real vet verification.
- Push notifications are not supported; notifications are shown only inside the application.
- MrrBot depends on a free model. If that model is withdrawn, the constant in the code must be updated.
- Payments, advertising, PETVET integration and real clinic data are out of scope.

### Changes since the first report

The first report was prepared on 6 November 2026. The decisions that changed during development are listed below.

| Topic | First report | Final |
|---|---|---|
| File storage | Firebase Storage | Base64 images in Firestore (ADR-001) |
| State management | Not specified | Riverpod |
| Dog breed | "A dog breed" | Golden Retriever |
| Species and breeds | Cat and dog, two breeds | Five species, four breeds with rules; birds and fish only for finding vets |
| Phone privacy | In the `users` document | A separate private document, readable only with an accepted request |
| Rejected requests | Not specified | 30-day waiting period; the recipient may allow an earlier request |
| Request spam | None | Counter and spam box |
| Transfer recipient | Not specified | Share code, to keep email addresses private |
| AI | None | MrrBot (ADR-002) |
| Development environment | Not specified | Firebase Emulator Suite and a seed script |

### Division of work

In the first report, the work was divided into vet finding and matching. In practice, it was divided by layer.

**Toprak Budunoğlu:** project skeleton and setup guide, data models, repository interfaces and the fake data layer, Firebase implementations, security rules and their tests, eligibility and request rules, the seed script, new species and breed rules, the dark theme, MrrBot's model connection.

**Ceren Parmaksız:** all screens (sign-in and registration, map and clinics, reviews, pet profile, document upload, vet screens, profile, matching, notifications, transfer), the calico theme, MrrBot's chat screen and character, extending the demo data (new pets, vet4–vet12, photos), bug fixes on Android.

Each task was developed on its own branch and merged into `main` through a pull request. The reasoning behind decisions is recorded in `PLAN.md` and `docs/adr/`.
