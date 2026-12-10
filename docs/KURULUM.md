# Yeni bir bilgisayarda kurulum

Proje iki farklı ortamda geliştiriliyor: Toprak Linux'ta, Ceren Windows'ta. Bu belge, repoyu yeni klonlayan birinin (ya da onun Claude Code ajanının) projeyi çalıştırması için gerekenleri anlatır. Hangi terminal, editör ve tarayıcının kullanılacağı kişiye kalmıştır; aşağıdaki komutlar Linux terminalinde, PowerShell'de ve Git Bash'te aynı şekilde çalışır.

## Faz 0 tamamlandı, tekrarlanmaz

Flutter projesi, Firebase bağlantısı ve emülatör ayarları repoda hazır. Şunları **çalıştırma**:

- `flutter create` (mevcut dosyaların üzerine yazar)
- `flutterfire configure` (`lib/firebase_options.dart` ve `android/app/google-services.json` repoda; yeniden çalıştırmak Firebase projesinde gereksiz yeni uygulama kayıtları açar)
- `firebase init` (`firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json` repoda)

## Gerekenler

| Araç | Not |
|---|---|
| Git | Windows'ta [Git for Windows](https://git-scm.com/download/win); Git Bash da onunla gelir. |
| Flutter (stable) | Dart 3.14 veya üstü. `flutter doctor` ile kontrol et; sadece "Flutter" ve "Android toolchain" satırlarının yeşil olması yeterli. |
| Android Studio | Android SDK, lisanslar (`flutter doctor --android-licenses`) ve en az bir Android emülatörü (AVD). |
| Android NDK | Sürüm **28.2.13676358** (Flutter bu sürümü istiyor; 30.0 ile derleme hata veriyor). Android Studio → Settings → Languages & Frameworks → Android SDK → SDK Tools → "NDK (Side by side)" → sağ alttaki "Show Package Details" ile 28.2.13676358'i seç. Gradle ilk derlemede eksikse kendisi de indirmeye çalışır. |
| Node.js | 20 veya üstü. `firebase-tools`, `firestore-tests/` ve `tools/seed/` için. |
| Firebase CLI | `npm install -g firebase-tools` |
| Java (JDK) | 21 veya üstü. Firestore emülatörü Java ile çalışır; `java -version` ile kontrol et. |
| Tarayıcı | Herhangi biri. Web, sadece günlük arayüz işi için. |

`flutterfire` CLI gerekmez.

Claude Code kullanıyorsan: projede dört eklenti tanımlı (`.claude/settings.json`). Projeyi Claude Code'da ilk açtığında bunları kurmak isteyip istemediğin sorulur; onayla. Bu eklentilerden `security-guidance` Python 3.8+ ve `bash` ister. Windows'ta Python'u kur ve Git for Windows'la gelen Git Bash'in `PATH`'te olduğundan emin ol.

## İlk çalıştırma

```sh
flutter pub get
firebase emulators:start --import ./emulator-data
```

`emulator-data/` demo verisini içerir (hesaplar aşağıdaki tablodakilerle aynı, ayrıca 12 klinik). Emülatör kapanınca uygulamada yapılan değişiklikler silinir, bir sonraki açılışta veri yine temiz gelir. Emülatörleri başlatmak için Firebase projesine erişim gerekmeyebilir; komut giriş isterse `firebase login` çalıştır (proje sahibi seni Firebase projesine eklemiş olmalı).

Ayrı bir terminalde:

```sh
flutter run --dart-define=USE_EMULATOR=true
```

Android emülatörü açıkken bu komut uygulamayı orada açar. Web için:

```sh
flutter run -d web-server --web-port 3000 --dart-define=USE_EMULATOR=true
```

Sonra tarayıcıda `localhost:3000` adresini aç. Emulator UI: `localhost:4000`.

## Yapay zeka asistanı

Asistan OpenRouter'a bağlanır ve bir API anahtarı ister (ADR-002). Anahtar git'e girmez:

1. `secrets.example.json` dosyasını kopyala, kopyanın adını `secrets.json` yap (proje kök klasöründe kalsın).
2. İçindeki `OPENROUTER_API_KEY` değerine anahtarı yaz. Anahtarı Toprak'tan özelden al ya da https://openrouter.ai/keys adresinden kendin oluştur.
3. Uygulamayı çalıştırırken komutun sonuna `--dart-define-from-file=secrets.json` ekle:

```sh
flutter run --dart-define=USE_EMULATOR=true --dart-define-from-file=secrets.json
```

Bu ek olmadan uygulama yine çalışır, sadece asistan "API anahtarı tanımlı değil" der. `secrets.json` `.gitignore`'dadır; GitHub Desktop'ta değişiklikler arasında görünüyorsa commit'leme.

## Sahte veriyle çalıştırma

Ekran geliştirirken emülatör gerekmez:

```sh
flutter run --dart-define=USE_FAKE=true
```

Uygulama bellekte tutulan kurgusal veriyle açılır, Firebase'e bağlanmaz; uygulama kapanınca yapılan değişiklikler silinir. Hesapların hepsinin şifresi `test1234`:

| E-posta | Kim | Hayvanları ve senaryodaki yeri |
|---|---|---|
| `sahip1@vetmatch.test` | Ayşe (sahip) | Sfenks Pamuk, uygun, gelen bir eşleşme isteği var; melez Zeytin, kısırlaştırılmış; British Shorthair Gri, uygun. Spam kutusunda bir kişi var |
| `sahip2@vetmatch.test` | Mehmet (sahip) | Sfenks Duman, uygun, Pamuk'a istek göndermiş; Golden Retriever Bal ve Hollanda Lop Kartopu, uygun |
| `sahip3@vetmatch.test` | Zeynep (sahip) | Golden Retriever Altın, göz muayenesi onay bekliyor; Sfenks Tarçın ve Hollanda Lop Badem, uygun |
| `sahip4@vetmatch.test` | Elif (sahip) | British Shorthair Karamel, uygun; muhabbet kuşu Limon; Hollanda Lop Fındık, uygun |
| `sahip5@vetmatch.test` | Burak (sahip) | British Shorthair Paşa, PKD1 testi onay bekliyor; Golden Retriever Odin ve Sfenks Leyla, uygun |
| `sahip6@vetmatch.test` | Selin (sahip) | Hollanda Lop Pofuduk, uygun; palyaço balığı Mercan; Golden Retriever Max, uygun |
| `vet1@vetmatch.test` | Dr. Ece Kaya (veteriner) | Kayısı Veteriner Kliniği; Paşa'nın PKD1 testi onay bekliyor |
| `vet2@vetmatch.test` | Dr. Can Demir (veteriner) | Fırat Hayvan Hastanesi; Altın'ın göz muayenesi onay bekliyor |
| `vet3@vetmatch.test` | Dr. Deniz Yıldız (veteriner) | Beydağı Egzotik Hayvan Kliniği |
| `vet4@vetmatch.test` | Dr. Ali Er (veteriner) | Patiler Veteriner Polikliniği |
| `vet5@vetmatch.test` | Dr. Merve Tan (veteriner) | Kernek Veteriner Kliniği |
| `vet6@vetmatch.test` | Dr. Okan Uz (veteriner) | İnönü Pati Kliniği |
| `vet7@vetmatch.test` | Dr. Seda Bal (veteriner) | Dilek Veteriner Polikliniği |
| `vet8@vetmatch.test` | Dr. Emre Gül (veteriner) | Yeşilyurt Hayvan Sağlığı Merkezi |
| `vet9@vetmatch.test` | Dr. Nil Ateş (veteriner) | Battalgazi Kedi Kliniği |
| `vet10@vetmatch.test` | Dr. Umut Sarı (veteriner) | Turgut Özal Veteriner Kliniği |
| `vet11@vetmatch.test` | Dr. İpek Ay (veteriner) | Paşaköşkü Veteriner Kliniği |
| `vet12@vetmatch.test` | Dr. Tolga Kurt (veteriner) | Malatya Egzotik ve Kuş Kliniği |

Sahte veride 4 klinik ve vet1–vet4 var; vet5–vet12 ve diğer 8 klinik sadece emülatör verisinde (`emulator-data/`).

Veri `lib/data/fake/fake_seed.dart` dosyasında.

## Kural testleri ve demo verisi

Güvenlik kuralı testleri emülatörü kendileri açıp kapatır; başka bir terminalde emülatör açıksa önce onu kapat (portlar çakışır):

```sh
cd firestore-tests
npm install
npm test
```

Demo verisini değiştirdiysen (`tools/seed/seed.js`) yeniden üret. Bu da emülatörü kendisi açar, veriyi yazar ve `emulator-data/` klasörüne aktarır:

```sh
cd tools/seed
npm install
npm run seed
```

`npm install` her klasörde bir kez yeterli.

## Windows notları

- Geliştirici Modu'nu aç: Ayarlar → Sistem → Geliştiriciler için → Geliştirici Modu. Flutter, eklentili projelerde symlink kullanır; bu mod kapalıysa `flutter pub get` ya da `flutter run` "Building with plugins requires symlink support" hatası verir.
- Emülatörler ilk açılışta Windows Güvenlik Duvarı izni isteyebilir (Java ve Node için). "Özel ağlar" için izin vermek yeterli; emülatörler sadece bu bilgisayardan (`127.0.0.1`) erişilir.
- Android emülatörü için donanım hızlandırma (Windows Hypervisor Platform) açık olmalı; Android Studio'nun SDK Manager'ı bunu kontrol eder.
- `cd firestore-tests && npm test` gibi `&&` içeren komutlar PowerShell 7'de ve Git Bash'te çalışır, eski Windows PowerShell 5.1'de çalışmaz. 5.1 kullanıyorsan iki komutu ayrı satırlarda çalıştır.
- Satır sonlarını `.gitattributes` belirler: dosyalar Windows'ta da LF ile gelir (`.bat`, `.cmd`, `.ps1` hariç). Editörünün bunları CRLF'ye çevirmesine izin verme.

## Kontrol

Kurulum tamamsa `flutter analyze` sorun bulmaz, `flutter test` ve `firestore-tests` içinde `npm test` geçer. Emülatörler `--import ./emulator-data` ile açıkken `USE_EMULATOR=true` ile çalışan uygulamada `sahip1@vetmatch.test` / `test1234` ile giriş yapılabilir ve ana sayfada klinikler listelenir.
