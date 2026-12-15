# NegLife

[English](README.md) | **Türkçe**

Su içtikçe yükselen ve canlanan bir denizle, günlük su hedefini takip eden Android uygulaması.

![Sürüm](https://img.shields.io/badge/sürüm-1.3.1-0A4F78)
![Platform](https://img.shields.io/badge/platform-Android%207.0%2B-2E9E6B)
![Lisans](https://img.shields.io/badge/lisans-MIT-F2A541)
![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?logo=flutter&logoColor=white)

<img src="assets/icon/icon.png" alt="NegLife uygulama simgesi" width="140">

Her bardakta ekrandaki su yükselir ve denize yeni canlılar gelir. Hedefe ulaşınca bir balina görünür. Uygulama seçtiğin saatler arasında saat başı hatırlatma gönderir. Hesap açmak gerekmez, kayıtlar telefonda tutulur.

## İçindekiler

- [Ekran görüntüleri](#ekran-görüntüleri)
- [Özellikler](#özellikler)
- [Kurulum](#kurulum)
- [Testler](#testler)
- [Proje yapısı](#proje-yapısı)
- [Nasıl çalışır?](#nasıl-çalışır)
- [İzinler ve gizlilik](#izinler-ve-gizlilik)
- [Sorun giderme](#sorun-giderme)
- [Bilinen sınırlar](#bilinen-sınırlar)
- [Lisanslar](#lisanslar)

## Ekran görüntüleri

<p align="center">
  <img src="docs/screenshots/bugun.png" alt="Bugün ekranı: 2.500 ml hedefin 2.050 ml'sinde balıklar, denizanaları ve kaplumbağa" width="240">
  <img src="docs/screenshots/gecmis.png" alt="Geçmiş ekranı: 15 günlük seri ve son 7 günün grafiği" width="240">
  <img src="docs/screenshots/akvaryum.png" alt="Akvaryum ekranı: 7 canlıdan 4'ü kazanılmış" width="240">
</p>
<p align="center">
  <img src="docs/screenshots/widget.png" alt="Deniz ve üç bardak butonuyla ana ekran widget'ı" width="480">
</p>
<p align="center"><sub>Bugün, Geçmiş ve Akvaryum ekranları, altta ana ekran widget'ı. Görüntülerde örnek veri kullanıldı.</sub></p>

## Özellikler

### Bugün: canlı deniz

Deniz, hedefin ne kadarını tamamladığını gösterir. Gökyüzü de günün saatine göre değişir.

| Hedefin | Denize gelen |
| ---: | --- |
| %20'si | Balık sürüsü |
| %40'ı | Palyaço balıkları |
| %60'ı | Denizanaları |
| %80'i | Kaplumbağa |
| %100'ü | Balina |

- **Hızlı ekleme:** Üç hazır bardaktan birine dokunman yeterli. Başlangıçta 200, 330 ve 500 ml'dir. Basılı tutarak miktarı değiştirebilirsin.
- **Başka miktar:** "Diğer" ile bardağı parmağınla doldurabilir ya da miktarı klavyeyle yazabilirsin.
- **Tempo:** Günün saatine göre geride olup olmadığını ve sıradaki canlıya ne kadar kaldığını görürsün.
- **Geri al:** Yanlış eklediğin son kaydı tek dokunuşla silersin.

### Akvaryum: seriyle kazanılan canlılar

Hedefini üst üste tamamladığın günler yeni canlılar kazandırır. Kazandığın canlı, serin bozulsa da sende kalır. İstemediklerini denizde gizleyebilirsin.

| Seri | Canlı |
| ---: | --- |
| 1 gün | Denizyıldızı |
| 3 gün | Denizatı |
| 7 gün | Ahtapot |
| 14 gün | Vatoz |
| 30 gün | Köpekbalığı |
| 60 gün | Yunus |
| 100 gün | Denizgergedanı |

### Geçmiş

- Son 7 günün grafiği ve aylık takvim
- Su kaydedilen günlerin ortalaması, güncel seri ve en uzun seri
- Seçilen günün kayıtları ve tek tek silme

Her günün hedefi ayrı saklanır. Hedefini değiştirdiğinde geçmiş günlerin sonucu değişmez.

### Hatırlatmalar

- Seçtiğin aralıkta her saat başı bildirim gelir. Başlangıç aralığı 09:00 ile 22:00 arasıdır.
- Bildirimdeki butonlarla uygulamayı açmadan su ekleyebilir veya hatırlatmayı 15 dakika erteleyebilirsin.
- Hedefini tamamladığında günün kalan hatırlatmaları susar.

### Ana ekran widget'ı

Denizin küçük hâlini ana ekranda gösterir. Bardak butonlarıyla uygulamayı açmadan su eklenir ve su yükselme animasyonu oynar. Widget kendiliğinden gelmez, iki yoldan biriyle eklenir:

- **Uygulamadan:** **Ayarlar > Ana ekrana widget ekle** butonuna dokun ve telefonun açtığı pencerede onayla.
- **Ana ekrandan:** Boş bir yere basılı tut, **Widget'lar** menüsünü aç ve "NegLife denizi" widget'ını ana ekrana sürükle.

Widget'ı kaldırmak kayıtları silmez. Yeniden eklendiğinde bugünkü miktar aynen görünür. Kenarlarından çekilerek boyutu değiştirilebilir.

### Ayarlar

- 500 ile 5.000 ml arasında günlük hedef
- Kiloya göre hedef önerisi (kilo × 33 ml, 100 ml'ye yuvarlanır)
- Bardak miktarları, hatırlatma saatleri ve deneme bildirimi
- Açık, koyu veya telefona uyan görünüm

Hedef 4.000 ml'yi ya da son bir saatte içilen miktar 1.000 ml'yi aşarsa uygulama uyarı gösterir.

> NegLife tıbbi bir uygulama değildir. Hedef önerisi yalnızca bir başlangıç noktasıdır. Böbrek veya kalp rahatsızlığın varsa ya da gebeysen hedefini doktoruna danış.

## Kurulum

### Gerekenler

- Flutter 3.38 veya üzeri (Dart 3.10.7+)
- Android SDK 36 ve JDK 17 veya üzeri
- Android 7.0 (API 24) veya üzeri bir telefon ya da emülatör

Kurulumunu `flutter doctor` ile kontrol edebilirsin.

### Çalıştırma

Proje klasöründe:

```bash
flutter pub get
flutter run
```

### APK oluşturma

```bash
flutter build apk --release
```

Dosya `build/app/outputs/flutter-apk/app-release.apk` konumunda oluşur. Bağlı telefona kurmak için:

```bash
flutter install --release
```

> Release sürümü şu anda debug anahtarıyla imzalanır. Bu, kişisel kullanım için yeterlidir. Başka bir bilgisayarda derlenen APK farklı anahtarla imzalanacağı için mevcut kurulumun üzerine yüklenmez. Uygulamayı kaldırmak kayıtları siler.

## Testler

```bash
flutter analyze
flutter test
```

Testler şunları kapsar:

- Hatırlatma planı ve hedef dolunca susma
- Kayıtların kalıcılığı, gün değişimi ve seri hesabı
- Bildirimden ve widget'tan eklenen suyun kayıtlara işlenmesi
- Canlı kazanma kutlaması ve ilk açılış akışı
- Ekranların farklı boyutlarda ve büyük yazıyla taşmadan açılması

## Proje yapısı

```text
lib/
├── main.dart          Uygulama girişi, tema ve alt menü
├── store.dart         Kayıtlar, hedef, seri hesabı ve ayarlar
├── reminders.dart     Hatırlatma planı ve bildirimler
├── background.dart    Bildirim ve widget işlemlerinin arka planı
├── creatures.dart     Akvaryum canlıları ve çizimleri
├── theme.dart         Renkler, yazı tipleri ve sayı biçimleri
├── screens/           İlk açılış, Bugün, Geçmiş, Akvaryum, Ayarlar
└── widgets/           Deniz sahnesi, grafikler, bardaklar, düzenleyiciler

android/app/src/main/kotlin/com/sercanmertyuz/neglife/
├── MainActivity.kt    Android giriş ekranı
├── WaterWidget.kt     Ana ekran widget'ı ve animasyonu
├── SeaPainter.kt      Widget'taki denizin çizimi
└── Inbox.kt           Widget dokunuşlarının saklanması ve işlenmesi

test/                  Birim ve arayüz testleri
assets/                Uygulama simgesi ve yazı tipleri
```

### Kullanılan paketler

| Paket | Görevi |
| --- | --- |
| `shared_preferences` | Kayıtları ve ayarları telefonda saklar |
| `flutter_local_notifications` | Hatırlatmaları planlar ve gösterir |
| `timezone`, `flutter_timezone` | Bildirimleri yerel saate göre kurar |
| `home_widget` | Uygulama ile widget arasında veri taşır |
| `intl`, `flutter_localizations` | Türkçe tarih, sayı ve arayüz metinleri |

## Nasıl çalışır?

**Durum yönetimi:** Tüm durum `AppStore` içindedir. `ChangeNotifier` tabanlıdır, ek bir durum yönetimi paketi kullanılmaz.

**Çizimler:** Deniz ve canlılar görsel dosyası olarak değil, kodla çizilir. Telefonda animasyonlar kapalıysa sahne hareketsiz gösterilir.

**Hatırlatma planı:** Her saat için günlük tekrarlanan bir bildirim kurulur. Böylece hatırlatmalar uygulama uzun süre açılmasa da sürer. Hedef dolunca o günün kalan saatleri iptal edilir ve sonraki günler için tek seferlik bildirimler kurulur. Uygulama yeniden açıldığında günlük düzene dönülür.

**Widget kayıtları:** Dokunuş şu sırayla işlenir:

1. Miktar hemen diske yazılır (`Inbox.kt`).
2. Widget yeni toplamı gösterir.
3. Arka planda açılan Flutter motoru kaydı uygulamaya işler.

Üçüncü adım aksarsa kayıt kaybolmaz, bir sonraki dokunuşta ya da uygulama açılınca işlenir.

> **Geliştirici notu:** `home_widget` paketinin WorkManager yolu bilerek kapatıldı. WorkManager bir uygulama bileşenini açıp kapattığında Android widget'ı sıfırlıyor ve dokunuşlar su eklemek yerine uygulamayı açıyordu. `AndroidManifest.xml` içindeki ilgili `tools:node="remove"` satırını kaldırma.

## İzinler ve gizlilik

| İzin | Neden gerekli? |
| --- | --- |
| Bildirim gönderme | Su hatırlatmalarını göstermek |
| Tam zamanlı alarm | Hatırlatmaları saat başında göndermek |
| Açılışta çalışma | Telefon yeniden başlayınca hatırlatmaları geri kurmak |

Kullanılan paketler titreşim ve ağ durumunu görme gibi birkaç izin daha ekler. Release sürümünde internet izni yoktur. Uygulama hesap, reklam veya analiz aracı içermez.

Android'in kendi yedekleme özelliği kapatılmadı. Telefonunda Google yedeklemesi açıksa uygulama verileri de Google hesabındaki yedeğe dahil olabilir.

## Sorun giderme

**Hatırlatma gelmiyor.** Ayarlar ekranında "Bildirim izni kapalı" uyarısı varsa izin ver, ardından deneme bildirimi gönder.

**Hatırlatmalar geç geliyor.** Telefonun pil ayarlarından NegLife için kısıtlamayı kaldır. Bazı üreticiler arka plan işlerini varsayılan olarak kısıtlar.

**APK yüklenmiyor.** Telefondaki sürüm farklı bir anahtarla imzalanmış olabilir. Eski sürümü kaldırmak sorunu çözer ama kayıtları da siler.

## Bilinen sınırlar

- Yalnızca Android hedeflenir. `ios/` klasörü durur ama iOS sürümü derlenip denenmedi.
- Arayüz yalnızca Türkçedir.
- Uygulama içinde yedekleme ve geri yükleme yoktur.
- Yalnızca su takip edilir, çay ve kahve gibi içecekler ayrılmaz.

## Lisanslar

Baloo 2 ve Nunito yazı tipleri SIL Open Font License 1.1 ile lisanslanmıştır. Metinleri [OFL-Baloo2.txt](assets/fonts/OFL-Baloo2.txt) ve [OFL-Nunito.txt](assets/fonts/OFL-Nunito.txt) dosyalarındadır.

Proje kodu [MIT Lisansı](LICENSE) ile yayımlanmıştır. Lisans metni İngilizcedir.
