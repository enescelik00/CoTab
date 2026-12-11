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
| 1 (gerçek fişler) | | | | | | | |

## Hata çıkınca ne yapılır?

1. Hatalı fişin `.txt` dosyası klasörde kalır; böylece hata bir test olarak durur.
2. Hatanın nedeni yazılır: OCR metni yanlış mı okudu (ör. `TOPLAM` yerine `T0PLAM`), yoksa metin doğru ama ayrıştırıcı mı yanlış eşleştirdi?
3. Ayrıştırıcı hatasıysa `lib/utils/receipt_parser.dart` düzeltilir ve `test/receipt_parser_test.dart`'a o duruma özel bir test eklenir. Diğer bütün fişlerin testleri de geçmeye devam etmeli.
4. OCR hatasıysa (metin hiç okunmamış) çekim önerisi yazılır: daha iyi ışık, fişi düzleştirme, tam üstten çekim. Bu öneriler kullanıcı testinde ve demo videosunda kullanılır.

## Bilinen sınırlar

- Ayrıştırma kural tabanlıdır (düzenli ifadeler). Kural dışı fiş düzenleri (ör. restoran adisyonları, el yazısı) okunamayabilir; bu durumda onay ekranı alanları boş açar ve kullanıcı elle doldurur.
- İndirim satırları kalem olarak alınmaz; indirimli fişte kalemlerin toplamı fiş toplamından büyük çıkar ve onay ekranı uyarı verir.
- ML Kit yalnızca Latin alfabesi modeliyle çalışır ve cihaz üzerinde çalışır; internet gerekmez.
