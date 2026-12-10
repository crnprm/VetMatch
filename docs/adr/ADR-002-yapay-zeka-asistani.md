# ADR-002: Yapay zeka asistanı

**Durum:** Kabul edildi
**Tarih:** 5 Aralık 2026
**Karar verenler:** Toprak Budunoğlu, Ceren Parmaksız

## Bağlam

Uygulamaya hayvan sahiplerinin soru sorabileceği bir sohbet ekranı eklenmesi istendi. Asistan "hayvanımın hangi testleri eksik", "hayvanımı hangi veterinere götürebilirim" gibi soruları uygulamadaki verilere dayanarak, hayvan bakımıyla ilgili genel soruları da kendi bilgisiyle yanıtlamalı.

Kısıtlar:
- Sunucu yok; Cloud Functions kullanılmıyor (ADR-001). Model isteği telefondan atılmak zorunda.
- Ders projesi; ücretsiz bir model yeterli.
- Uygulamadaki veriler kurgusal, ama telefon ve adres gibi alanlar yine de dışarı gönderilmemeli.

## Karar

- Model: OpenRouter üzerinden `nvidia/nemotron-3.5-super-vl:free`, `http` paketiyle doğrudan telefondan çağrılır. Model adı tek bir sabitte durur (`OpenRouterAssistantRepository.model`). İlk seçilen `baidu/ernie-5.5-flash-preview:free` Aralık 2026'da ücretli olup ücretsiz listeden kalktı (OpenRouter 404 dönüyordu); 10 Aralık'ta Nemotron'a geçildi.
- Veri modele araç çağırma (tool calling) ile değil, her soruda sistem mesajına yazılarak verilir: kullanıcının hayvanları, uygunluk sorunları (`lib/domain/eligibility.dart` ile hesaplanmış), geçerli testleri, eksik testleri yapabilen en yakın klinikler ve klinik listesi. Veri küçük olduğu için bu daha basit ve daha güvenilir; model tarih hesabı yapmaz.
- Testi yapabilen klinik, testin gerektirdiği imkândan bulunur (`lib/domain/test_clinics.dart`).
- Sadece hayvan sahiplerine açık. Sohbet sadece telefon belleğinde tutulur, Firestore'a yazılmaz; başka kullanıcı giriş yapınca sıfırlanır.
- Modele sadece giriş yapan kullanıcının kendi hayvanları ve herkese açık klinik bilgileri gider. Kullanıcıların telefonu, adresi ve başka kullanıcıların hayvanları gönderilmez.
- API anahtarı `--dart-define-from-file=secrets.json` ile verilir. `secrets.json` `.gitignore`'dadır; şablonu `secrets.example.json`.

## Değerlendirilen seçenekler

### Seçenek A: Telefondan doğrudan istek (seçilen)
**Artıları:** Ek servis yok, kurulumu kolay.
**Eksileri:** Anahtar APK'nın içine girer; APK'yı açan biri çıkarabilir.

### Seçenek B: Araya bir sunucu (ör. Cloudflare Worker)
**Artıları:** Anahtar telefona hiç gelmez.
**Eksileri:** Projeye yeni bir servis ve hesap ekler; ders projesinin kapsamını aşar.

## Sonuçlar

- Anahtar sızabileceği için sadece bu uygulamaya ayrılmış bir anahtar kullanılır ve OpenRouter'da bu anahtara kredi sınırı konur.
- Ücretsiz modelin dakika ve gün başına istek sınırı var; aşılınca kullanıcıya Türkçe bir mesaj gösterilir. Ücretsiz ve "preview" model ileride kaldırılabilir; o zaman sadece model sabiti değişir.
- Ücretsiz modellerde sağlayıcı konuşmaları kaydedebilir. Gönderilen veri kurgusal ve kişisel iletişim bilgisi içermiyor.
