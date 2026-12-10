# VetMatch

**[Türkçe](#türkçe) · [English](#english)**

---

<a id="türkçe"></a>

## Türkçe

> Yakındaki veteriner kliniklerini bulmayı ve veteriner onaylı sağlık testlerine dayalı eşleştirmeyi tek uygulamada birleştiren Android uygulaması.

**Durum:** Proje raporu · Aralık 2026 · Hazırlayanlar: Toprak Budunoğlu / Ceren Parmaksız

### İçindekiler

1. [Proje Özeti](#1-proje-özeti)
2. [Teknolojiler](#2-teknolojiler)
3. [Kapsam](#3-kapsam)
4. [Kullanıcı Rolleri](#4-kullanıcı-rolleri)
5. [Mimari](#5-mimari)
6. [Veri Modeli](#6-veri-modeli)
7. [Akışlar ve Durum Geçişleri](#7-akışlar-ve-durum-geçişleri)
8. [Güvenlik](#8-güvenlik)
9. [Yapay Zeka Asistanı: MrrBot](#9-yapay-zeka-asistanı-mrrbot)
10. [Test ve Doğrulama](#10-test-ve-doğrulama)
11. [İlk Rapordan Farklar](#11-ilk-rapordan-farklar)
12. [İş Bölümü](#12-iş-bölümü)
13. [Demo ve Kurulum](#13-demo-ve-kurulum)

### 1. Proje Özeti

Mobil Programlama dersi için iki kişilik ekiple yaklaşık 6 haftada geliştirilen bir Android uygulaması. Üç parçadan oluşur:

- **Veteriner bulucu:** Kullanıcı yakınındaki klinikleri harita ve listede görür. Klinikleri baktıkları türlere (kedi, köpek, tavşan, kuş, balık) ve imkânlarına (ekokardiyografi, röntgen, göz muayenesi, egzotik hayvan muayenesi, 7/24 acil vb.) göre süzer, puanlar ve yorumlar.
- **Sağlık kontrollü eşleştirme:** Bir hayvanın çiftleştirme için aday olabilmesi, ırkına özgü sağlık testlerinin veteriner onaylı belgelerle kanıtlanmasına bağlıdır. Uygun hayvanların sahipleri birbirine istek gönderir; istek kabul edilince telefon numaraları görünür.
- **MrrBot:** Hayvan sahiplerinin "hayvanımın hangi testleri eksik", "hangi kliniğe götürebilirim" gibi sorularını uygulamadaki verilere dayanarak yanıtlayan yapay zeka asistanı.

Tüm veriler (klinikler, veteriner hesapları, hayvanlar, sağlık raporları) kurgusaldır; gerçek klinik ya da kişi adı kullanılmadı.

### 2. Teknolojiler

| Katman | Seçim |
|---|---|
| Arayüz | **Flutter** (Dart 3) |
| Durum yönetimi | **Riverpod** (kod üretimi olmadan, elle yazılmış provider'lar) |
| Yönlendirme | **go_router** |
| Kimlik doğrulama | **Firebase Auth** (e-posta ve şifre) |
| Veritabanı | **Cloud Firestore** ve güvenlik kuralları |
| Sağlık belgeleri | Firestore'da sıkıştırılmış görsel (base64), ayrı bir koleksiyonda (ADR-001) |
| Harita ve konum | **flutter_map** (OpenStreetMap), **geolocator** |
| Yapay zeka asistanı | **OpenRouter** üzerinden ücretsiz bir dil modeli, **http** paketiyle (ADR-002) |
| İletişim | **url_launcher** (arama ve WhatsApp) |
| Geliştirme ortamı | **Firebase Emulator Suite**, Node.js ile yazılmış seed script'i |
| Sürüm kontrolü | **Git + GitHub** (her iş ayrı dalda, PR ile birleşti) |

- Sunucu tarafında kod yok; Cloud Functions ve Firebase Storage kullanılmadı. İş mantığı telefonda, yetki kontrolleri Firestore güvenlik kurallarında.
- Mesafe ve uygunluk telefonda hesaplanır. "Süresi doldu" durumu veritabanına yazılmaz, `validUntil` tarihinden hesaplanır.
- Demo, Android emülatöründe Firebase Emulator Suite üzerinde çalışır. Web sürümü sadece geliştirme kolaylığı için.

### 3. Kapsam

#### Yapılanlar
- Hayvan sahibi ve veteriner rolleriyle giriş; sahipler kendileri kayıt olur, veteriner hesapları seed script'iyle oluşturulur.
- Harita ve liste üzerinde klinikler, mesafeye göre sıralama, tür ve imkân filtreleri, klinik detayı (adres, telefon, çalışma saatleri, fotoğraf), yıldız puanı ve yorum. Veteriner kendi kliniğinin adres, telefon, saat ve fotoğrafını güncelleyebilir.
- Hayvan profili: tür, ırk, cinsiyet, doğum tarihi, kısırlaştırma durumu, 15 haneli çip numarası ve fotoğraf. Kuş ve balıkta çip ve kısırlaştırma sorulmaz.
- Sağlık belgesi yükleme (fotoğraf seçilir, sıkıştırılır, klinik ve veteriner seçilir), bekleyen belgeyi geri çekme, veteriner onayı veya sebepli red.
- Dört ırk için eşleştirme kuralı (aşağıdaki tablo). Melezler, muhabbet kuşu ve palyaço balığı eşleştirmeye kapalıdır; bu hayvanların sahipleri uygulamayı veteriner bulmak için kullanır.
- Süreli uygunluk: testin süresi dolan hayvan aday listesinden düşer. Uygun olmayan hayvan için sebepler tek tek listelenir ("Eksik test: …", "Kısırlaştırılmış" gibi).
- Aday listesi (il ve ilçeye göre süzülebilir), istek gönderme, kabul, red, "reddet ve engelle", geri çekme; reddedilen isteğe 30 gün sonra ya da alıcı izin verirse yeniden istek.
- İstek spam'ine karşı sayaç ve spam kutusu, kullanıcı engelleme ve engel kaldırma.
- Kabulden sonra telefon, isteğe bağlı açık adres, arama ve WhatsApp düğmeleri.
- Hayvan kaydını kaldırma ve paylaşım koduyla (ör. `VM-A1B2`) sahiplik devri.
- Uygulama içi bildirimler (gelen istek, kabul, belge onayı gibi); okunan ve silinen bildirimler hesaba kaydedilir.
- Açık (calico kedi) ve koyu (siyah kedi) tema; seçim telefonda saklanır.
- MrrBot sohbet ekranı (sadece hayvan sahipleri için).

| Irk | Zorunlu testler | Yaş sınırı |
|---|---|---|
| Sfenks (kedi) | HCM taraması (ekokardiyografi) | 12–84 ay |
| British Shorthair (kedi) | HCM taraması, PKD1 DNA testi | 12–84 ay |
| Golden Retriever (köpek) | Kalça ve dirsek skorlaması, göz muayenesi | 24–96 ay |
| Hollanda Lop (tavşan) | Diş ve çene muayenesi | 6–36 ay |

Testlerin seçimi kaynaklara dayanıyor (UFAW, Langford, UC Davis VGL, RSPCA, BSAVA). Geçerlilik süreleri ve yaş sınırları demo değeridir, ayrıntısı `PLAN.md`'de.

#### Kapsam dışı
Ödeme, gerçek veteriner kimlik doğrulaması, PETVET entegrasyonu, reklam, telefona gelen anlık bildirimler (push), gerçek klinik verisi.

### 4. Kullanıcı Rolleri

Her veteriner hesabı bir kliniğe bağlıdır.

| Rol | Yapabildikleri |
|---|---|
| **Hayvan sahibi** | Klinik arama, puanlama ve yorumlama; hayvan profili; belge yükleme ve geri çekme; eşleşme isteği gönderme, kabul, red; engelleme; hayvan devri; MrrBot |
| **Veteriner** | Kendisine gönderilen belgeleri görme, onaylama ya da red sebebi yazarak reddetme; kliniğinin bilgilerini güncelleme |

Kullanıcı kendi rolünü veteriner yapamaz; bunu güvenlik kuralları engeller.

### 5. Mimari

```
lib/
  core/          emülatör bağlantısı, tema, yardımcılar (mesafe, tarih, yaş)
  data/
    models/        veri sınıfları (elle yazılmış fromMap / toMap)
    repositories/  soyut arayüzler
    firebase/      Firestore ve Auth implementasyonları
    fake/          bellek içi sahte implementasyonlar
    openrouter/    yapay zeka asistanı bağlantısı
  domain/        saf Dart iş mantığı: uygunluk, istek kuralları, testi yapabilen klinik
  providers/     Riverpod provider'ları
  features/      ekranlar (auth, home, clinics, pets, health, matching, transfer, vet, profile, notifications, assistant)
firestore.rules  güvenlik kuralları
firestore-tests/ kural testleri
tools/seed/      emülatöre demo verisi yazan script
```

- Ekranlar Firebase'e doğrudan erişmez: ekran → provider → repository arayüzü → Firebase (ya da sahte) implementasyon.
- Uygunluk ve istek kuralları (`lib/domain/`) Flutter'dan ve Firebase'den bağımsızdır, birim testleriyle yazıldı.
- `--dart-define=USE_FAKE=true` ile uygulama Firebase'e bağlanmadan, bellekteki sahte veriyle açılır. Arayüz işi ilk haftalarda bu sayede Firebase katmanını beklemeden başladı.

### 6. Veri Modeli

| Koleksiyon | Temel alanlar |
|---|---|
| `users` | rol, ad, paylaşım kodu, il ve ilçe, (veteriner ise) bağlı klinik |
| `users/{uid}/private/contact` | telefon, isteğe bağlı açık adres |
| `users/{uid}/private/blocks` | engellenen kullanıcılar (sadece sahibi görür) |
| `users/{uid}/private/notifications` | okunan ve silinen bildirimler |
| `users/{uid}/spamSenders` | spam kutusuna düşen kişiler |
| `clinics` ve `clinics/{id}/reviews` | ad, konum, bakılan türler, imkânlar, adres, telefon, çalışma saatleri, puan; yorumlar (kişi başına bir) |
| `pets` | sahip, tür, ırk, cinsiyet, doğum tarihi, kısırlaştırma, çip no, aktif mi |
| `healthRecords` | hayvan, test türü, veteriner, klinik, durum, red sebebi, onay ve geçerlilik tarihi |
| `healthDocuments` | belgenin görseli (sadece sahip ve veteriner okur) |
| `breedRules` | ırk, zorunlu testler ve geçerlilik süreleri, yaş sınırları |
| `matchRequests` | gönderen ve alan hayvan, sahipler, durum, spam sayacı |
| `requestStats` | bir kişinin diğerine gönderdiği isteklerin sayacı |
| `contactShares` | telefonu görebilen iki kullanıcı |
| `transferRequests` | devredilen hayvan, eski ve yeni sahip, durum |
| `userPhotos`, `petPhotos`, `clinicPhotos` | sıkıştırılmış fotoğraflar |

Hayvanlar silinmez, "aktif mi" alanı kapatılır; bağlı sağlık kayıtları ve istekler bozulmaz. Tam alan listesi `PLAN.md`'de.

### 7. Akışlar ve Durum Geçişleri

Akışlar kullanıcının hata yapabileceği varsayımıyla tasarlandı: yanlış kliniğe giden belge geri çekilebilir, iptal edilen istek yeniden gönderilebilir.

#### Sağlık belgesi
`beklemede` → `onaylandı` / `reddedildi` / `geri çekildi`; onaylanan belge `validUntil` geçince süresi dolmuş sayılır.

- Sahip belgenin fotoğrafını yükler, testi ve onaylayacak kliniği ve veterineri seçer. Listede sadece veterineri olan klinikler çıkar.
- Görsel en fazla 1280 piksel genişliğe sıkıştırılır; 900 KB'ı geçerse yükleme reddedilir.
- Veteriner onaylar ya da kısa bir sebep yazarak reddeder; sahip sebebi görür ve yeniden yükleyebilir.

#### Uygunluk
Hayvan aktif, kısırlaştırılmamış, yaşı ırk sınırları içinde ve ırkının her zorunlu testi onaylı ve süresi geçmemişse aday olur. Aday listesi: aynı ırk, karşı cinsiyet, uygun ve sahibi engellenmemiş hayvanlar.

#### Eşleşme isteği
`beklemede` → `kabul edildi` / `reddedildi` / `geri çekildi` / `iptal edildi`

- Kabulde aynı işlemde (batch) iki kullanıcı arasında bir iletişim paylaşımı oluşur; telefonlar birbirine görünür.
- Reddedilen istek aynı hayvan çiftine 30 gün tekrar gönderilemez; reddeden kişi bu süreyi erken kaldırabilir.
- Aynı hayvana 3 dakikada 5 ya da aynı kişinin hayvanlarına 10 dakikada 15 istek gönderen kişi alıcının spam kutusuna düşer. Alıcı "spam değil" der ya da engeller; gönderen bunu görmez.
- Engelleme bekleyen istekleri iptal eder ve iletişim paylaşımını siler.

#### Hayvan kaydını kaldırma
Hayvan pasif yapılır ve bekleyen istekleri aynı işlemde iptal edilir.

#### Sahiplik devri
Eski sahip, yeni sahibin paylaşım koduyla devir isteği gönderir; yeni sahip kendi hesabından kabul eder. Kabulde hayvan, sağlık kayıtları ve belgeleri yeni sahibe geçer, bekleyen eşleşme istekleri iptal edilir. Ekranda not: uygulama içi devir, PETVET'teki yasal sahip değişikliği bildiriminin yerine geçmez.

### 8. Güvenlik

Sunucu kodu olmadığı için bütün yetki kontrolü `firestore.rules` dosyasında. Başlıcaları:

- Sağlık belgesinin görselini sadece hayvanın sahibi ve seçilen veteriner okur. Belgeyi sadece o kliniğe bağlı veteriner onaylayabilir.
- Telefon ve adres `private/contact` belgesindedir; başkası sadece aralarında kabul edilmiş bir istek varsa okuyabilir.
- İstek gönderirken kurallar hayvanların aynı ırk ve karşı cinsten olduğunu, engel olmadığını, spam sayacının doğru arttığını ve 30 gün kuralını denetler.
- Engel listesi sadece sahibine görünür. Engellenen kişi istek göndermeye çalışırsa genel bir "İstek gönderilemedi" mesajı alır.
- Kullanıcı kendi rolünü değiştiremez, `breedRules` ve klinikler istemciden yazılamaz.

### 9. Yapay Zeka Asistanı: MrrBot

MrrBot, hayvan sahiplerinin alt menüden açtığı bir sohbet ekranıdır. Bir kedi karakteri olarak çizildi: açık temada calico, koyu temada mavi gözlü albino.

- **Bağlantı:** Uygulama OpenRouter üzerinden ücretsiz bir dil modeline doğrudan telefondan istek atar. Model adı kodda tek bir sabitte durur; ücretsiz modeller zamanla değişebildiği için model tek satırla değiştirilebilir.
- **Veriye erişim:** Model veritabanına bağlanmaz. Her soruda uygulama, kullanıcının hayvanlarını, her hayvanın uygunluk durumunu ve sebeplerini, geçerli testlerini, eksik testleri yapabilen en yakın klinikleri ve klinik listesini bir sistem mesajına yazar. Uygunluğu modele hesaplatmak yerine uygulamanın kendi hesabı verilir; model tarih hesabı yapmadığı için yanlış cevap riski azalır.
- **Gizlilik:** Modele sadece giriş yapan kullanıcının kendi hayvanları ve herkese açık klinik bilgileri gider. Telefon, adres ve başka kullanıcıların verisi gönderilmez. Sohbet sadece telefonun belleğinde tutulur, veritabanına yazılmaz.
- **Kurallar:** Model Türkçe ve kısa cevap verir, sadece evcil hayvan konularında konuşur, teşhis koymaz, ilaç ya da doz önermez, acil durumda 7/24 açık kliniğe yönlendirir ve listede olmayan bir klinik ya da test uydurmaz.
- **Anahtar:** OpenRouter API anahtarı `secrets.json` dosyasında durur ve git'e girmez. Anahtar uygulamanın içine gömüldüğü için sadece bu projeye ayrılmış, harcama sınırı olan bir anahtar kullanılır.

### 10. Test ve Doğrulama

- **103 Flutter testi:** uygunluk ve istek kuralları (`lib/domain/`), testi yapabilen klinik eşleştirmesi, modellerin gidiş-dönüş testleri, MrrBot'un sistem mesajı ve bağlantısı (sahte sunucu cevabıyla), sahte veriyle provider akışları.
- **58 güvenlik kuralı testi:** `@firebase/rules-unit-testing` ile Firestore emülatörüne karşı; istek gönderme, kabul, spam, engelleme, belge onayı, devir ve uygulamanın çalıştırdığı liste sorguları.
- Ekranlar Android emülatöründe ve Chrome'da elle denendi. MrrBot'a gerçek modelle örnek sorular soruldu (eksik testler, uygun klinik, acil belirti, konu dışı soru).
- Kural ve uygunluk mantığında önce test yazıldı.

### 11. İlk Rapordan Farklar

İlk rapor 6 Kasım 2026'da yazıldı. Geliştirme sırasında değişen kararlar:

| Konu | İlk rapor | Son hâli |
|---|---|---|
| Dosya depolama | Firebase Storage | Firestore'da base64 görsel. Storage yeni projelerde kart bağlamayı gerektiriyor (ADR-001) |
| Durum yönetimi | Belirtilmemişti | Riverpod |
| Köpek ırkı | "Bir köpek ırkı" | Golden Retriever |
| Türler ve ırklar | Kedi ve köpek, iki ırk | Beş tür, kuralı olan dört ırk; kuş ve balık sadece veteriner bulma için |
| Telefon gizliliği | `users` belgesinde | Ayrı gizli belgede, kabul edilmiş isteğe bağlı |
| Reddedilen istek | Belirtilmemişti | 30 gün bekleme, alıcı erken izin verebilir |
| İstek spam'i | Yoktu | Sayaç ve spam kutusu |
| Devirde alıcı | Belirtilmemişti | Profildeki kısa paylaşım kodu; e-postalar gizli kalsın diye |
| Yapay zeka | Yoktu | MrrBot (ADR-002) |
| Geliştirme ortamı | Belirtilmemişti | Firebase Emulator Suite ve seed script'i |

### 12. İş Bölümü

İlk raporda iş, veteriner bulma ve eşleştirme olarak ikiye bölünmüştü. Uygulamada bölünme katmana göre oldu:

- **Toprak Budunoğlu:** proje iskeleti ve kurulum rehberi, veri modelleri, repository arayüzleri ve sahte veri katmanı, Firebase implementasyonları, güvenlik kuralları ve testleri, uygunluk ve istek kuralları, seed script'i, yeni türler ve ırk kuralları, koyu tema, MrrBot'un model bağlantısı.
- **Ceren Parmaksız:** ekranların tamamı (giriş ve kayıt, harita ve klinikler, yorumlar, hayvan profili, belge yükleme, veteriner ekranları, profil, eşleşme ekranları, bildirimler, devir), calico tema, MrrBot'un sohbet ekranı ve karakteri, demo verisinin genişletilmesi (yeni hayvanlar, vet4–vet12, fotoğraflar), Android'deki hata düzeltmeleri.

Her iş ayrı bir dalda yapıldı ve pull request ile `main`'e birleşti. Kararlar `PLAN.md` ve `docs/adr/` altında kayıtlı.

### 13. Demo ve Kurulum

**Demo senaryosu:** Sfenks sahibi ekokardiyografi yapan bir klinik bulur, raporunu yükler; veteriner onaylar; kedi aday olur; uygun bir adaya istek gönderilir ve kabul edilir; iki tarafın telefonu görünür. Arada sahip MrrBot'a kedisinin eksik testlerini ve gidebileceği klinikleri sorar.

Demo verisi: 6 hayvan sahibi, 12 veteriner, 12 klinik, 18 hayvan. Bütün hesapların şifresi `test1234`; hesap listesi ve kurulum adımları [`docs/KURULUM.md`](docs/KURULUM.md)'de.

```sh
firebase emulators:start --import ./emulator-data
flutter run --dart-define=USE_EMULATOR=true --dart-define-from-file=secrets.json
```

---

<a id="english"></a>

## English

> An Android app that combines finding nearby veterinary clinics with breeding matches based on vet-approved health tests.

**Status:** Project report · December 2026 · Prepared by: Toprak Budunoğlu / Ceren Parmaksız

### Contents

1. [Overview](#1-overview)
2. [Technologies](#2-technologies)
3. [Scope](#3-scope)
4. [User Roles](#4-user-roles)
5. [Architecture](#5-architecture)
6. [Data Model](#6-data-model)
7. [Flows and State Transitions](#7-flows-and-state-transitions)
8. [Security](#8-security)
9. [AI Assistant: MrrBot](#9-ai-assistant-mrrbot)
10. [Testing](#10-testing)
11. [Changes Since the First Report](#11-changes-since-the-first-report)
12. [Division of Work](#12-division-of-work)
13. [Demo and Setup](#13-demo-and-setup)

### 1. Overview

An Android app built for the Mobile Programming course by a two-person team in about 6 weeks. It has three parts:

- **Vet finder:** users see nearby clinics on a map and in a list, filter them by species treated (cat, dog, rabbit, bird, fish) and capabilities (echocardiography, X-ray, eye exam, exotic animal exam, 24/7 emergency, etc.), and rate and review them.
- **Health-checked matching:** an animal can only be a breeding candidate once its breed's required health tests are proven with vet-approved documents. Owners of eligible animals send each other requests; phone numbers become visible after a request is accepted.
- **MrrBot:** an AI assistant that answers owners' questions such as "which tests is my pet missing" or "which clinic can I take it to", using the app's own data.

All data (clinics, vet accounts, animals, health reports) is fictional; no real clinic or person names are used.

### 2. Technologies

| Layer | Choice |
|---|---|
| UI | **Flutter** (Dart 3) |
| State management | **Riverpod** (hand-written providers, no code generation) |
| Routing | **go_router** |
| Authentication | **Firebase Auth** (email and password) |
| Database | **Cloud Firestore** with security rules |
| Health documents | Compressed images (base64) in a separate Firestore collection (ADR-001) |
| Map and location | **flutter_map** (OpenStreetMap), **geolocator** |
| AI assistant | A free language model through **OpenRouter**, called with the **http** package (ADR-002) |
| Contact | **url_launcher** (call and WhatsApp) |
| Development | **Firebase Emulator Suite**, a Node.js seed script |
| Version control | **Git + GitHub** (each task on its own branch, merged by PR) |

- There is no server-side code; Cloud Functions and Firebase Storage are not used. Business logic runs on the phone, authorization lives in the Firestore security rules.
- Distance and eligibility are computed on the phone. "Expired" is never written to the database; it is derived from `validUntil`.
- The demo runs on the Android emulator against the Firebase Emulator Suite. The web build is only a development convenience.

### 3. Scope

#### Done
- Sign-in with owner and vet roles; owners register themselves, vet accounts are created by the seed script.
- Clinics on a map and in a list, sorted by distance, with species and capability filters, a detail page (address, phone, opening hours, photo), star ratings and reviews. A vet can update their clinic's address, phone, hours and photo.
- Pet profile: species, breed, sex, birth date, neutered status, 15-digit microchip number and photo. Birds and fish are not asked for a chip or neutering.
- Health document upload (pick a photo, compress it, choose a clinic and vet), withdrawing a pending document, vet approval or rejection with a reason.
- Matching rules for four breeds (table below). Mixed breeds, budgies and clownfish cannot be matched; their owners use the app to find vets.
- Time-limited eligibility: an animal whose test has expired drops out of the candidate list. For an ineligible animal, each reason is listed ("Missing test: …", "Neutered", etc.).
- Candidate list (filterable by province and district), sending, accepting, rejecting, "reject and block", withdrawing; a rejected request can be resent after 30 days, or earlier if the recipient allows it.
- A request counter and a spam box against request spam, blocking and unblocking users.
- After acceptance: phone, optional street address, call and WhatsApp buttons.
- Removing a pet and transferring ownership with a share code (e.g. `VM-A1B2`).
- In-app notifications (incoming request, acceptance, document approval, etc.); read and deleted notifications are saved to the account.
- Light (calico cat) and dark (black cat) themes; the choice is saved on the phone.
- MrrBot chat screen (owners only).

| Breed | Required tests | Age range |
|---|---|---|
| Sphynx (cat) | HCM screening (echocardiography) | 12–84 months |
| British Shorthair (cat) | HCM screening, PKD1 DNA test | 12–84 months |
| Golden Retriever (dog) | Hip and elbow scoring, eye exam | 24–96 months |
| Holland Lop (rabbit) | Dental and jaw exam | 6–36 months |

The tests are based on sources (UFAW, Langford, UC Davis VGL, RSPCA, BSAVA). Validity periods and age ranges are demo values; details are in `PLAN.md`.

#### Out of scope
Payments, real vet identity verification, PETVET integration, ads, push notifications, real clinic data.

### 4. User Roles

Every vet account belongs to a clinic.

| Role | Can do |
|---|---|
| **Owner** | Search, rate and review clinics; manage pet profiles; upload and withdraw documents; send, accept and reject match requests; block users; transfer pets; MrrBot |
| **Vet** | See documents sent to them, approve them or reject them with a reason; update their clinic's details |

Users cannot make themselves vets; the security rules prevent it.

### 5. Architecture

```
lib/
  core/          emulator connection, theme, helpers (distance, dates, age)
  data/
    models/        data classes (hand-written fromMap / toMap)
    repositories/  abstract interfaces
    firebase/      Firestore and Auth implementations
    fake/          in-memory fake implementations
    openrouter/    AI assistant connection
  domain/        pure Dart business logic: eligibility, request rules, which clinic can do a test
  providers/     Riverpod providers
  features/      screens (auth, home, clinics, pets, health, matching, transfer, vet, profile, notifications, assistant)
firestore.rules  security rules
firestore-tests/ rules tests
tools/seed/      script that writes demo data to the emulator
```

- Screens never touch Firebase directly: screen → provider → repository interface → Firebase (or fake) implementation.
- Eligibility and request rules (`lib/domain/`) are independent of Flutter and Firebase and were written with unit tests.
- With `--dart-define=USE_FAKE=true` the app runs on in-memory fake data without connecting to Firebase. This let UI work start in the first weeks without waiting for the Firebase layer.

### 6. Data Model

| Collection | Main fields |
|---|---|
| `users` | role, name, share code, province and district, (for vets) clinic |
| `users/{uid}/private/contact` | phone, optional street address |
| `users/{uid}/private/blocks` | blocked users (visible only to the owner) |
| `users/{uid}/private/notifications` | read and deleted notifications |
| `users/{uid}/spamSenders` | people moved to the spam box |
| `clinics` and `clinics/{id}/reviews` | name, location, species, capabilities, address, phone, hours, rating; reviews (one per person) |
| `pets` | owner, species, breed, sex, birth date, neutered, chip number, active |
| `healthRecords` | pet, test type, vet, clinic, status, rejection reason, approval and expiry dates |
| `healthDocuments` | the document image (readable only by the owner and the vet) |
| `breedRules` | breed, required tests and their validity, age range |
| `matchRequests` | sending and receiving pet, owners, status, spam counter |
| `requestStats` | counter of requests one person sent to another |
| `contactShares` | the two users who can see each other's phone |
| `transferRequests` | pet, old and new owner, status |
| `userPhotos`, `petPhotos`, `clinicPhotos` | compressed photos |

Pets are never deleted; the "active" flag is turned off, so linked health records and requests stay intact. The full field list is in `PLAN.md`.

### 7. Flows and State Transitions

The flows assume users make mistakes: a document sent to the wrong clinic can be withdrawn, a cancelled request can be sent again.

#### Health document
`pending` → `approved` / `rejected` / `withdrawn`; an approved document counts as expired once `validUntil` passes.

- The owner uploads a photo of the document and picks the test and the clinic and vet that will approve it. Only clinics with a vet are listed.
- The image is compressed to at most 1280 px wide; uploads over 900 KB are refused.
- The vet approves, or rejects with a short reason; the owner sees the reason and can upload again.

#### Eligibility
A pet is a candidate when it is active, not neutered, within its breed's age range, and every required test is approved and not expired. Candidate list: same breed, opposite sex, eligible, owner not blocked.

#### Match request
`pending` → `accepted` / `rejected` / `withdrawn` / `cancelled`

- On acceptance a contact share between the two users is created in the same batch; their phones become visible to each other.
- A rejected request cannot be resent for the same pair for 30 days; the person who rejected it can lift this early.
- Someone who sends 5 requests to the same pet within 3 minutes, or 15 to the same person's pets within 10 minutes, lands in the recipient's spam box. The recipient marks them "not spam" or blocks them; the sender does not see this.
- Blocking cancels pending requests and deletes the contact share.

#### Removing a pet
The pet is set inactive and its pending requests are cancelled in the same batch.

#### Ownership transfer
The old owner sends a transfer request with the new owner's share code; the new owner accepts from their own account. On acceptance the pet, its health records and documents move to the new owner, and pending match requests are cancelled. On-screen note: an in-app transfer does not replace the legal change-of-owner notice in PETVET.

### 8. Security

With no server code, all authorization is in `firestore.rules`. The main rules:

- A health document image is readable only by the pet's owner and the chosen vet. Only a vet of that clinic can approve it.
- Phone and address live in `private/contact`; someone else can read them only if there is an accepted request between them.
- When a request is sent, the rules check same breed and opposite sex, no block, a correct spam counter increment and the 30-day rule.
- The block list is visible only to its owner. A blocked user who tries to send a request gets a generic "Request could not be sent" message.
- Users cannot change their own role; `breedRules` and clinics cannot be written from the client.

### 9. AI Assistant: MrrBot

MrrBot is a chat screen owners open from the bottom bar. It is drawn as a cat: calico in the light theme, a blue-eyed albino in the dark theme.

- **Connection:** the app calls a free language model on OpenRouter directly from the phone. The model name is a single constant in the code; free models change over time, so switching is a one-line change.
- **Data access:** the model has no database access. With each question the app writes the user's pets, each pet's eligibility and its reasons, valid tests, the nearest clinics that can do the missing tests, and the clinic list into a system message. The model gets the app's own eligibility result instead of working it out, so it does no date arithmetic and is less likely to be wrong.
- **Privacy:** only the signed-in user's own pets and public clinic information are sent. Phone numbers, addresses and other users' data are not. The chat is kept only in the phone's memory, never in the database.
- **Rules:** the model answers briefly in Turkish, talks only about pets, does not diagnose, does not suggest medicines or doses, sends emergencies to a 24/7 clinic, and does not make up clinics or tests that are not in its list.
- **Key:** the OpenRouter API key is in `secrets.json`, which is not in git. Because the key is built into the app, a key used only for this project, with a spending limit, is used.

### 10. Testing

- **103 Flutter tests:** eligibility and request rules (`lib/domain/`), matching tests to clinics, model round trips, MrrBot's system message and connection (against a fake server response), provider flows on fake data.
- **58 security rules tests** with `@firebase/rules-unit-testing` against the Firestore emulator: sending, accepting, spam, blocking, document approval, transfer, and the list queries the app runs.
- Screens were tested by hand on the Android emulator and in Chrome. MrrBot was asked sample questions with a real model (missing tests, suitable clinic, emergency symptom, off-topic question).
- Tests were written first for the rules and eligibility logic.

### 11. Changes Since the First Report

The first report was written on 6 November 2026. Decisions that changed during development:

| Topic | First report | Final |
|---|---|---|
| File storage | Firebase Storage | Base64 images in Firestore. Storage now requires a billing card for new projects (ADR-001) |
| State management | Not specified | Riverpod |
| Dog breed | "A dog breed" | Golden Retriever |
| Species and breeds | Cat and dog, two breeds | Five species, four breeds with rules; birds and fish only for finding vets |
| Phone privacy | In the `users` document | Separate private document, tied to an accepted request |
| Rejected request | Not specified | 30-day wait, the recipient can allow earlier |
| Request spam | None | Counter and spam box |
| Transfer recipient | Not specified | Short share code on the profile, so emails stay private |
| AI | None | MrrBot (ADR-002) |
| Development setup | Not specified | Firebase Emulator Suite and a seed script |

### 12. Division of Work

The first report split the work into vet finding and matching. In practice the split was by layer:

- **Toprak Budunoğlu:** project skeleton and setup guide, data models, repository interfaces and the fake data layer, Firebase implementations, security rules and their tests, eligibility and request rules, the seed script, new species and breed rules, the dark theme, MrrBot's model connection.
- **Ceren Parmaksız:** all screens (sign-in and registration, map and clinics, reviews, pet profile, document upload, vet screens, profile, matching screens, notifications, transfer), the calico theme, MrrBot's chat screen and character, extending the demo data (new pets, vet4–vet12, photos), bug fixes on Android.

Each task was done on its own branch and merged into `main` with a pull request. Decisions are recorded in `PLAN.md` and `docs/adr/`.

### 13. Demo and Setup

**Demo scenario:** a Sphynx owner finds a clinic that does echocardiography and uploads the report; the vet approves it; the cat becomes a candidate; a request is sent to a suitable match and accepted; both phones become visible. Along the way the owner asks MrrBot which tests the cat is missing and which clinics it can go to.

Demo data: 6 owners, 12 vets, 12 clinics, 18 pets. Every account's password is `test1234`; the account list and setup steps are in [`docs/KURULUM.md`](docs/KURULUM.md) (Turkish).

```sh
firebase emulators:start --import ./emulator-data
flutter run --dart-define=USE_EMULATOR=true --dart-define-from-file=secrets.json
```
