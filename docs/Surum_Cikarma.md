# Kararlı APK Çıkarma ve Sürüm Etiketleme

Sorumlu: Enes Yahya Bodur · Faz 4 görevi: "Son hata düzeltmeleri ve kararlı APK'nın etiketlenmesi"

Demo günü canlı hata riskine karşı (bkz. Road_Map risk tablosu) Kapı 2'den (25 Aralık) sonra kararlı bir APK çıkarılır, sürüm numarası verilir ve git'te etiketlenir. Demo ve kullanıcı testi her zaman bu APK ile yapılır.

## 1. Sürüm öncesi kontrol listesi

Hepsi `main` dalında, son PR'lar birleştirildikten sonra yapılır.

- [ ] `git checkout main` ve `git pull`
- [ ] `flutter pub get`
- [ ] `flutter analyze` → "No issues found!"
- [ ] `flutter test` → bütün testler geçiyor
- [ ] `docs/CHANGELOG.md`'nin en üstünde bu sürümün kaydı var
- [ ] `pubspec.yaml`'daki `version:` artırıldı (aşağıya bakın)
- [ ] Firebase yapılandırma dosyası (`android/app/google-services.json`) bilgisayarda var; **depoya eklenmez**

## 2. Sürüm numarası

`pubspec.yaml`: `version: 1.0.0+1` → `isim+derleme`. Android'de `versionName` ve `versionCode` buradan gelir.

| Ne zaman | Sürüm | Not |
| --- | --- | --- |
| Kapı 2, özellik dondurma (25 Aralık) | `1.0.0+2` | Kullanıcı testi ve demo videosu bu APK ile |
| Final öncesi hata düzeltmeleri | `1.0.1+3`, `1.0.2+4`, … | Her düzeltmede derleme numarası (+) bir artar |
| Final sunumu | son `1.0.x` | Demo telefonuna bu kurulur |

## 3. APK'yı derleme

```bash
flutter clean
flutter pub get
flutter build apk --release
```

Çıktı: `build/app/outputs/flutter-apk/app-release.apk`. Dosyayı `CoTab-1.0.0.apk` gibi sürüm numarasıyla yeniden adlandırın.

Not: Release derlemesi şimdilik debug anahtarıyla imzalanıyor (`android/app/build.gradle.kts`). Telefona doğrudan kurmak ve demo için bu yeterli. Play Store kapalı test yayını (opsiyonel) yapılırsa ayrı bir yükleme anahtarı (`*.keystore`, `.gitignore`'da) gerekir.

ML Kit release derlemesinde ProGuard kuralları `android/app/proguard-rules.pro` dosyasındadır. Release APK'da fiş taramayı ve QR okumayı (mobile\_scanner da ML Kit kullanır) mutlaka bir kez deneyin; kural eksikse yalnızca release'te çöker.

## 4. Telefonda duman testi (5 dakika)

APK'yı temiz kurulumla (önce eski sürümü kaldırarak) gerçek telefonda deneyin:

- [ ] Kayıt ol / giriş yap
- [ ] Grup oluştur, ikinci telefondan davet koduyla katıl
- [ ] Eşit bölüştürmeli bir harcama ekle; iki telefonda bakiyeler aynı
- [ ] Uçak modunda harcama ekle, interneti aç; diğer telefona geçti
- [ ] Grup sayfasındaki fiş simgesinden fiş tara → onay ekranında "Bölüştürmeye geç" görünüyor → kalem bölüştürmesi → kaydet; harcama listesinde fiş simgesi var
- [ ] QR ile katıl: bir telefonda davet QR'ını göster, diğerinde okut
- [ ] Alışveriş listesi: ürün ekle, alındı işaretle, "Harcama olarak ekle" ile harcamaya çevir
- [ ] Nöbet ekle; hatırlatma bildirimi geliyor
- [ ] Hesaplaşma: önerilen ödemeyi kaydet
- [ ] Karanlık mod ve Türkçe dil

## 5. Etiketleme

Duman testi geçince:

```bash
git tag -a v1.0.0 -m "CoTab 1.0.0: feature freeze build"
git push origin v1.0.0
```

Ardından GitHub'da **Releases → Draft a new release** ile `v1.0.0` etiketine APK dosyası eklenir ve kısa sürüm notu (CHANGELOG'dan) yazılır. Böylece demo günü APK her zaman indirilebilir olur.

## 6. Demo günü yedek planı

- Demo telefonunda etiketli APK kurulu, test grubu ve örnek harcamalar hazır.
- Okunması kolay 2 örnek fiş yanınızda.
- İnternet olmazsa: uygulama SQLite ile çevrimdışı çalışır; senkron gösterimi için yedek ekran kaydı hazır olsun.
