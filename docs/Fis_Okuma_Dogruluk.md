# Fiş Okuma Doğruluk Ölçümü

Sorumlu: Enes Yahya Bodur · Faz 3 görevi: "Fiş okuma doğruluğunu 20+ gerçek fişle ölçme ve iyileştirme"

Bu doküman, fiş tarama modülünün (kamera → ML Kit OCR → `parseReceiptText` → onay ekranı) gerçek fişlerde ne kadar doğru çalıştığını nasıl ölçtüğümüzü anlatır. Ölçüm tekrarlanabilir olsun diye her fişin ham OCR metni depoya eklenir ve otomatik bir testle kontrol edilir.

## Neyi ölçüyoruz?

Kapsam dokümanındaki kabul ölçütü: "Farklı fiş örneklerinde tarih ve toplam tutar çıkarımının kontrol edilmesi; hatalı bilgilerin kullanıcı tarafından düzeltilebilmesi."

| Alan | Doğru sayılması için | Hedef |
| --- | --- | --- |
| Toplam (TOPLAM) | Kuruşu kuruşuna aynı | %90+ |
| Tarih | Gün, ay, yıl aynı | %90+ |
| KDV (TOPKDV) | Kuruşu kuruşuna aynı (fişte yoksa boş kalması da doğru) | %75+ |
| Mağaza adı | Fişin en üstündeki işletme adı (büyük/küçük harf önemsiz) | %75+ |
| Kalemler | Kalem sayısı aynı ve kalemlerin toplamı = fiş toplamı | %60+ |

Kalemlerin düşük hedefi bilinçli: risk tablosunda yazdığı gibi önce toplam ve tarih otomatik okunur, kalemler onay ekranında kullanıcı tarafından düzeltilir. Onay ekranı "kalemlerin toplamı fiş toplamıyla eşleşmiyor" uyarısını bu yüzden gösterir.

## Fiş nasıl eklenir? (bir fiş ≈ 2 dakika)

1. Uygulamada bir grubu aç, fiş simgesine dokun, fişin fotoğrafını çek (veya galeriden seç) ve **Metni oku**'ya bas.
2. Önizleme ekranındaki **Ham metin** bölümünü aç, metni seçip kopyala.
3. Metni `test/fixtures/receipts/` klasörüne yeni bir dosya olarak kaydet. Ad: `zincir_sıra.txt` (ör. `bim_3.txt`, `eczane_1.txt`). Türkçe karakterleri dosya adında kullanma.
4. Fişin gerçek değerlerini (OCR'a değil, kâğıt fişe bakarak) `test/fixtures/receipts/expected.json` dosyasına ekle: mağaza, tarih (`yyyy-MM-dd`), toplam ve KDV (kuruş cinsinden), kalem sayısı.
5. `flutter test test/receipt_fixtures_test.dart` çalıştır. Test çıktısında hangi alanın kaç fişte doğru okunduğu yazar.
6. Aşağıdaki kayıt tablosuna bir satır ekle.

Kişisel bilgi uyarısı: fişte kart numarasının son haneleri, isim veya telefon varsa `.txt` dosyasına eklemeden önce o satırları `XXXX` ile değiştir. Fiş fotoğrafları depoya eklenmez.

## Fotoğraftan test (satır konumlarıyla)

Ham metin yetmediğinde (eğik, yan çekilmiş veya buruşuk fişlerde sorun satırların sırasındadır) fotoğrafın OCR çıktısı satır konumlarıyla birlikte kaydedilir:

1. Fotoğrafları emülatöre veya telefona gönder ve `tool/receipt_ocr_dump.dart` aracını çalıştır (adımlar dosyanın başında yazıyor). Araç, uygulamanın kullandığı ML Kit okuyucusuyla her satırın metnini ve dört köşesini `ocr_dump.json` dosyasına yazar.
2. Her fotoğrafın satırlarını `test/fixtures/receipts/ocr/testN.json` olarak kaydet. Kart numarasını ve onay kodlarını sıfırla.
3. Fişin gerçek değerlerini `test/receipt_photo_test.dart` içindeki listeye ekle.
4. `flutter test test/receipt_photo_test.dart` çalıştır. Test, satır sıralamasını ve ayrıştırmayı uygulamadakiyle aynı şekilde çalıştırır ve her alanın doğruluğunu yazar.

## Çekim koşulları

Sonuçların karşılaştırılabilir olması için her fişin koşulu kaydedilir:

- **Işık:** gün ışığı / oda ışığı / loş
- **Fiş durumu:** düz / buruşuk / soluk (termal kâğıt silinmiş)
- **Açı:** tam üstten / eğik
- **Uzunluk:** kısa (≤ 5 kalem) / uzun (> 5 kalem)

En az 20 fiş; en az 5 farklı zincir (ör. Migros, BİM, A101, ŞOK, CarrefourSA, eczane, restoran) ve en az 4 buruşuk veya soluk fiş olmalı.

## Kayıt tablosu

| # | Dosya | Zincir | Koşul | Toplam | Tarih | KDV | Mağaza | Kalemler | Not |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | | | | ✓ / ✗ | ✓ / ✗ | ✓ / ✗ | ✓ / ✗ | 5/6 | |
| … | | | | | | | | | |

Özet (her ölçüm turunda güncelle):

| Tur | Tarih | Fiş sayısı | Toplam | Tarih | KDV | Mağaza | Kalemler |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 (örnek fişler) | Aralık 2026 | `test/fixtures/receipts` | `receipt_fixtures_test` çıktısına bak | | | | |
| 1 (gerçek fotoğraflar, düzeltmeden önce) | 11.12.2026 | 15 fotoğraf, 8 fiş | 6/15 | 9/15 | 7/15 | ölçülmedi | 5/15 (toplamı tutan 1/15) |
| 2 (gerçek fotoğraflar, düzeltmeden sonra) | 11.12.2026 | 15 fotoğraf, 8 fiş | 14/15 | 13/15 | 12/15 | 9/14 | 13/15 (toplamı tutan 13/15) |

Tur 1 ve 2'nin fotoğrafları: A101 (buruşuk, 2 çekim), Cankurtaran Sosyal Tesisleri (10 kalem), Köşem Pilav, Chef, bir restoran fişi, Beyoğlu Profiterol (yan, eğik, uzak ve bulanık, 4 çekim), Mevsim Balık Sofrası (3 çekim, biri çok uzaktan) ve indirimli bir e-arşiv faturası (2 çekim).

## Gerçek fotoğraflarda bulunan hatalar (11.12.2026)

| Hata | Görüldüğü fotoğraf | Neden | Çözüm |
| --- | --- | --- | --- |
| Yan çekilmiş fişte hiçbir şey okunmadı | test7 | Satırlar fotoğrafın y eksenine göre gruplanıyordu; fiş 90° dönükken bütün satırlar birbirine karıştı | `orderReceiptLines` satırların yazı yönünü ML Kit'in köşe noktalarından buluyor ve satırları fişin kendi yönüne göre grupluyor |
| Fiyatlar bir satır kayıyor (ürün yanlış fiyat alıyor) | test1, test2, test4, test10 | Eğik fotoğrafta sağdaki fiyat soldaki addan daha aşağıda kalıyor | Aynı döndürme ile çözüldü; buruşuk fişte hâlâ ayrı satıra düşen ad ve fiyat, ayrıştırıcıda birleştiriliyor |
| Toplam boş | test1, test2, test8, test9, test10, test12 | OCR etiketleri bozuyor: TOFLAM, TOPL AM, TOPL AH, TOPKDU, TOPKDY, KREDT | Etiketler harf harf karşılaştırılıyor, bir-iki harf hatasına izin veriliyor |
| "TOPLAM", "KREDİ 2.575,00", "2Adt X" ürün olarak alındı | test3, test9, test12 | Ürün aralığı yanlış belirleniyordu; "Adt" birimi ve tek başına "KREDİ" tanınmıyordu | Ürünler son başlık satırından (FİŞ NO, SAAT) ilk özet satırına (TOPKDV, TOPLAM, ödeme) kadar okunuyor; Adt ve "1 Adet x" satırları adet satırı sayılıyor |
| `*58,00` → `458,00`, `*600,00` → `3600,00` | test1, test8, test9 | Fiyatın önündeki yıldız rakam olarak okunuyor | Kalemler fiş toplamını tutmuyorsa ve tek bir kalemin ilk rakamı atılınca tutuyorsa o kalem düzeltiliyor |
| Tek ürün 730,80 (fiş 730,00) | test6 | Kuruş yanlış okundu | Tek ürünlü fişte fark 1 TL'den azsa ürün tutarı toplama eşitleniyor |
| "YİYECEK %10 455,00" → 10.455,00 | test5 | Boşluk binlik ayracı sayılıyordu | Satır içindeki fiyatlarda binlik ayracı olarak yalnızca nokta kabul ediliyor |
| Ürün adında "K10", "Z10", "*10", " 10" kaldı | test3, test6, test7, test11 | KDV oranı %10 farklı okunuyor | Ad sonundaki bozuk KDV oranları siliniyor |
| "900, 00", "*S4,55" okunmadı | test9, test10, test11 | OCR virgülden sonra boşluk koyuyor, 5'i S veya $ okuyor | İkisi de tutar olarak okunuyor |
| İndirimli faturada kalemler toplamı tutmadı | test14, test15 | İndirim kalemlere dağıtılmıyordu | Kalemler − indirim = toplam ise indirim kalemlere tutarları oranında dağıtılıyor |
| Tarih yanlış ya da boş | test2, test4, test14, test15 | "2)25", "20 26", "15.112026" | Rakam arasındaki ) → 0, l/I → 1; yılın içindeki boşluk ve kaybolan ikinci ayraç kabul ediliyor; saat alt satırdaysa oradan alınıyor |
| Mağaza "TuPKDV *54,55", "VLNIBO 5NA V D.", "Garanti BBVA" | test9, test10, test13 | İlk satırlar fişin üst kısmı değildi | Fiyatlı satırlar, vergi dairesi (V.D.), ":" içeren etiket satırları ve banka adları mağaza sayılmıyor |
| Uzaktan çekilen fotoğrafta ekran boş kaldı | test13 | OCR yalnızca 2 satır okudu | Toplam okunamazsa onay ekranı fişi düz, yakından ve gölgesiz yeniden çekmeyi öneriyor |

## Çekim koşulları

## Hata çıkınca ne yapılır?

1. Hatalı fişin `.txt` dosyası klasörde kalır; böylece hata bir test olarak durur.
2. Hatanın nedeni yazılır: OCR metni yanlış mı okudu (ör. `TOPLAM` yerine `T0PLAM`), yoksa metin doğru ama ayrıştırıcı mı yanlış eşleştirdi?
3. Ayrıştırıcı hatasıysa `lib/utils/receipt_parser.dart` düzeltilir ve `test/receipt_parser_test.dart`'a o duruma özel bir test eklenir. Diğer bütün fişlerin testleri de geçmeye devam etmeli.
4. OCR hatasıysa (metin hiç okunmamış) çekim önerisi yazılır: daha iyi ışık, fişi düzleştirme, tam üstten çekim. Bu öneriler kullanıcı testinde ve demo videosunda kullanılır.

## Bilinen sınırlar

- Ayrıştırma kural tabanlıdır (düzenli ifadeler). Kural dışı fiş düzenleri (ör. restoran adisyonları, el yazısı) okunamayabilir; bu durumda onay ekranı alanları boş açar ve kullanıcı elle doldurur.
- İndirim satırları kalem olarak alınmaz. Kalemler − indirim fiş toplamını tutuyorsa indirim kalemlere tutarları oranında dağıtılır; tutmuyorsa onay ekranı uyarı verir.
- Fotoğrafta fişin yanında başka bir kâğıt (etiket, başka fiş) varsa onun yazısı da okunur; mağaza adı yanlış gelebilir (test6). Fişi tek başına çekmek gerekir.
- Çok buruşuk fişte mağaza adı ve bazı ürün adları okunamaz (test1, test2). Tutarı okunan ama adı okunamayan ürün boş adla gelir, kullanıcı adını yazar.
- Çok uzaktan veya bulanık çekilen fotoğrafta (test9, test13) OCR çok az satır okur; bu bir ayrıştırma hatası değildir.
- ML Kit yalnızca Latin alfabesi modeliyle çalışır ve cihaz üzerinde çalışır; internet gerekmez.
