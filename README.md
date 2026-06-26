Youtube Link: https://youtu.be/9-4l8oXYfhM

# CepteVar

CepteVar, Flutter ile geliştirilmiş ve verilerini cihaz üzerindeki SQLite
veritabanında saklayan yerel bir mobil e-ticaret uygulamasıdır. Proje; ürün
inceleme, favoriler, sepet, ödeme simülasyonu, sipariş takibi ve profil yönetimi
gibi temel e-ticaret işlemlerini içerir.

Uygulama herhangi bir backend API, PostgreSQL, Firebase veya harici ödeme
servisine bağlı değildir. Veri işlemleri tamamen cihaz üzerinde gerçekleştirilir.

## Temel Özellikler

- Kullanıcı kaydı ve yerel oturum açma
- Şifrelerin hashlenerek SQLite veritabanına kaydedilmesi
- Telefon ve e-posta doğrulama simülasyonu
- Ürün listeleme, arama ve kategori filtreleme
- Ürün detayları, puanlama ve yorum sistemi
- Kullanıcıya özel favoriler ve sepet
- Adres ve banka kartı yönetimi
- CVV doğrulamalı yerel ödeme simülasyonu
- Sipariş oluşturma, listeleme ve durum takibi
- Türkçe, İngilizce ve Arapça arayüz desteği
- Debug modunda ürün ve sipariş yönetimi

## Kullanılan Teknolojiler

- Flutter ve Dart
- `sqflite`: SQLite veritabanı işlemleri
- `shared_preferences`: oturum, sepet, favoriler ve kullanıcı tercihleri
- `image_picker`: galeriden ürün görseli seçme
- `path` ve `path_provider`: yerel dosya yolları ve görsel saklama
- `intl` ve `flutter_localizations`: yerelleştirme desteği
- `go_router`: merkezi üst seviye rota yönetimi

## Mimari

Proje, öğretim elemanının istediği sorumluluk ayrımına göre dört ana pakete ayrılmıştır:

```text
main.dart (MaterialApp.router + Material 3)
       |
       v
router (GoRouter + rota sabitleri)
       |
       v
ui (shell + screens + widgets + formatters)
       |
       v
business (AppRepository + iş akışı servisleri)
       |
       v
data (DAO arayüzü -> DaoImpl -> DatabaseHelper -> SQLite)
```

- **Yönlendirme:** `lib/router`
- **Veri katmanı:** `lib/data/database`, `lib/data/models`, `lib/data/dao`
- **İş katmanı:** `lib/business`
- **Kullanıcı arayüzü:** `lib/ui/shell`, `lib/ui/screens`, `lib/ui/widgets`

Ekranlar doğrudan SQL sorgusu çalıştırmaz. UI tarafından yapılan veri talepleri
business katmanındaki `AppRepository` veya ilgili servis üzerinden soyut DAO
arayüzüne iletilir; SQLite sorgularını `DaoImpl` sınıfları yürütür.

## Proje Klasör Yapısı

```text
lib/
|-- main.dart
|-- router/
|   `-- app_router.dart
|-- data/
|   |-- database/
|   |-- models/
|   |-- dao/
|   `-- security/
|-- business/
`-- ui/
    |-- shell/
    |-- screens/
    |-- widgets/
    `-- formatters/
```

## SQLite Veritabanı

Çalışma zamanı veritabanının adı `ecommerce.db`, mevcut şema sürümü ise `7`dir.
Veritabanı uygulama açılırken otomatik oluşturulur ve gerekli migration işlemleri
çalıştırılır.

Kullanılan tablolar:

- `users`
- `address`
- `credit_card`
- `products`
- `orders`
- `users_address`
- `users_credit_card`
- `users_order`
- `email_verifications`
- `phone_verifications`
- `product_reviews` (değerlendirmeleri kullanıcı, sipariş ve ürün bazında saklar)

Temel CRUD sözleşmeleri aşağıdaki soyut DAO sınıflarıyla tanımlanır ve SQLite işlemleri karşılık gelen `DaoImpl` sınıfları tarafından yürütülür:

- `UserDao`
- `ProductDao`
- `AddressDao`
- `CreditCardDao`
- `OrderDao`
- `VerificationDao`
- `ReviewDao`

### Veri Güvenliği

- Kullanıcı şifreleri düz metin olarak saklanmaz; salt içeren iteratif hash
  biçiminde kaydedilir.
- Kart numarasının tamamı saklanmaz. Yerel demo tokenı, kart markası ve son dört
  hane kaydedilir.
- CVV düz metin olarak saklanmaz; doğrulama için hash değeri tutulur.
- Bu yapı eğitim ve final projesi amaçlıdır; gerçek finansal sistem güvenliği
  veya üretim ortamı için tasarlanmamıştır.

## Doğrulama Simülasyonu

Harici SMS veya e-posta servisi kullanılmamaktadır.

| Doğrulama türü | Simülasyon kodu |
| -------------- | --------------: |
| Telefon        |        `123456` |
| E-posta        |        `654321` |

Yeni kullanıcı telefon doğrulamasından sonra oluşturulur. Kullanıcı kaydıyla
birlikte e-posta doğrulama kaydı da `email_verifications` tablosuna eklenir.
Ödeme adımına geçilebilmesi için hem telefonun hem de e-posta adresinin
doğrulanmış olması gerekir.

## Ürün Görselleri

Başlangıç ürünlerinin görselleri `assets/Images/Products/` dizininden yüklenir.
Debug ürün yönetimi ekranında galeriden seçilen yeni görseller ise uygulamanın
belgeler dizinindeki `product_images` klasörüne kopyalanır. Kaydedilen dosya yolu
SQLite içindeki `products.product_image_url` alanında tutulur.

Uygulama kaldırıldığında Android, uygulamanın SQLite veritabanını ve belgeler
dizinini de siler. Kalıcı yedekleme için veritabanı ayrıca dışa aktarılmalıdır.

## Debug Yönetim Ekranları

Uygulama debug modunda çalışırken ana sayfanın üst çubuğunda hata ayıklama
simgesi görünür. Bu menüden:

- Ürün ekleme, düzenleme ve silme
- Sipariş durumunu güncelleme

işlemleri yapılabilir. Bu erişim yalnızca proje gösterimi içindir ve gerçek bir
yönetici yetkilendirme sistemi değildir.

## Kurulum ve Çalıştırma

Gereksinimler:

- Flutter SDK
- Android Studio veya Visual Studio Code
- Android emulatorü ya da fiziksel Android cihaz

Proje dizininde aşağıdaki komutları çalıştırın:

```powershell
flutter pub get
flutter run
```

Bağlı cihazları kontrol etmek için:

```powershell
flutter devices
```

## Veritabanını Dışa Aktarma

SQLite dosyası emulatorün veya cihazın uygulamaya özel dizininde bulunur.
DB Browser for SQLite ile incelemek için uygulama çalıştıktan sonra proje
dizininde şu komut kullanılabilir:

```powershell
cmd /c "adb exec-out run-as com.example.ceptevar cat databases/ecommerce.db > ecommerce_fixed.db"
```

Oluşan `ecommerce_fixed.db`, yalnızca dışa aktarıldığı andaki veritabanı
görüntüsüdür. Uygulamada sonradan yapılan değişiklikler bu dosyaya otomatik
yansımaz; güncel kayıtları görmek için komut yeniden çalıştırılmalıdır.

Alternatif olarak Android Studio içindeki **App Inspection > Database
Inspector** ekranından çalışan uygulamanın veritabanı canlı olarak incelenebilir.

## Proje Sınırları

- Gerçek SMS ve e-posta gönderimi yapılmaz.
- Gerçek banka veya ödeme sağlayıcısı kullanılmaz.
- Veriler cihazlar arasında senkronize edilmez.
- Uygulama kaldırıldığında uygulamaya özel yerel veriler silinir.
- Debug yönetim ekranları gerçek bir rol/yetki kontrolüne sahip değildir.

## Sürüm

- Uygulama: `1.0.0+1`
- SQLite şeması: `6`
