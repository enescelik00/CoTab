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

## Telefondan test raporu ile fiş ekleme (önerilen yol, bir fiş ≈ 1 dakika)

Bu yol telefonun kendi OCR çıktısını satır konumlarıyla kaydeder, doğru değerleri de testi yapanın onay ekranındaki düzeltmelerinden alır. Ayrıca not yazmak, ekran görüntüsü almak ya da emülatörde yeniden okutmak gerekmez.

1. Test APK'sını derle: `flutter build apk --release --dart-define=RECEIPT_TEST=true`. "Test raporunu kopyala" düğmesi yalnızca bu APK'da görünür; normal APK'da yoktur.
2. Fişi çek ve **Metni oku**'ya bas. Onay ekranında **bütün alanları kâğıt fişle karşılaştır** ve yanlışları düzelt: mağaza, tarih, toplam, indirim, ürün adları ve tutarları. Fazla ürünü sil, eksik ürünü ekle.
3. En alttaki **Test raporunu kopyala**'ya bas ve "Kontrol ettim, kopyala" ile onayla. Kart, onay, vergi ve telefon numaraları (6 ve daha uzun rakam dizileri, yıldızlardan sonraki kart haneleri) kopyalanmadan önce sıfırlanır. Fotoğraf rapora girmez.
4. Raporu bir metin dosyasına yapıştır (ör. `rapor.txt`) ve `dart run tool/add_receipt_report.dart rapor.txt` çalıştır. Araç satırları `test/fixtures/receipts/ocr/testN.json`, doğru değerleri `test/fixtures/receipts/photo_answers.json` dosyasına yazar.
5. `flutter test test/receipt_photo_test.dart` çalıştır.

**Bilinmeyen alanlar:** Rapor, ekrandaki değerleri doğru cevap sayar. Bu yüzden boş bırakılan alanlar, hâlâ kırmızı notu olan alanlar (okunamadı, kontrol et, 30 günden eski tarih) ve ekranda değiştirilemeyen KDV "bilinmiyor" olarak kaydedilir ve puana katılmaz. Ürünler ancak hepsinin adı ve tutarı dolu, notsuz ve ürünler − indirim = toplam ise bilinir. Düzeltilmemiş ama notsuz bir yanlış (ör. mağaza adında tek harf hatası) bilinemez; bu yüzden onay penceresi alanların fişle karşılaştırıldığını sorar.

## Geliştirme ve ölçüm fişleri

`photo_answers.json` dosyasında her fotoğrafın bir "set" değeri vardır:

- **dev (geliştirme):** Kurallar bu fişlerin hatalarına bakılarak yazılır. Testin alt sınırları yalnızca bu sete uygulanır.
- **measure (ölçüm):** Bu fişlerin hatalarına bakılıp kural yazılmaz, yalnızca puanları ölçülür. Ayrıştırıcının **görmediği** fişlerde ne kadar doğru olduğunu bu set gösterir; raporda bu sayı kullanılır.

Kurallar:

- Ayırmayı araç yapar: rapordan gelen her üç yeni fişten biri ölçüme gider (istenirse `--set dev` / `--set measure`).
- Aynı fişin bütün fotoğrafları aynı settedir (araç aynı tarih ve toplamdan aynı fişi tanır). Yoksa aynı fiş iki tarafta olur ve ölçüm bozulur.
- Ölçüm fişlerinin metnine bakılmaz, yalnızca test çıktısındaki puan satırına bakılır.
- Bir turun sonunda ölçüm fişleri geliştirme setine geçirilebilir ve yeni ölçüm fişleri toplanır; böylece hiçbir fiş kullanılmadan kalmaz.
- 18 eski fotoğrafın hepsi geliştirme setindedir: hepsine bakılarak kural yazıldı. Bu yüzden onların puanı iyimserdir.
- Ölçüm seti 15–20 fişten azken sayı oynaktır (bir fiş büyük fark yaratır); bunu raporda belirtmek gerekir.

## Metin dosyasıyla fiş ekleme (eski yol, bir fiş ≈ 2 dakika)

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
3. Fişin gerçek değerlerini `test/fixtures/receipts/photo_answers.json` dosyasına ekle.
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
| 3 (telefon testinden sonra) | 11.12.2026 | 15 fotoğraf, 8 fiş | 14/15 | 13/15 | 13/15 | 10/14, yanlış mağaza adı 0 | 14/15 (toplamı tutan 14/15) |
| 4 (yeni fişler eklenince, düzeltmeden önce) | 12.12.2026 | 18 fotoğraf, 11 fiş | 17/18 | 15/18 | 16/18 | 10/18, yanlış mağaza adı 1 | 17/18 |
| 4 (2. telefon testinden sonra) | 12.12.2026 | 18 fotoğraf, 11 fiş | 17/18 | 14/18 (önce yanlışlıkla 16/18 yazıldı, bkz. 5. tur) | 16/18 | 15/18, yanlış mağaza adı 0 | 17/18 (indirimle birlikte toplamı tutan 17/18) |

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
| İndirimli faturada kalemler toplamı tutmadı | test14, test15 | İndirim kalemlere dağıtılmıyordu | Kalemler − indirim = toplam ise indirim ayrı tutuluyor (4. turda değişti, aşağıya bak) |
| Tarih yanlış ya da boş | test2, test4, test14, test15 | "2)25", "20 26", "15.112026" | Rakam arasındaki ) → 0, l/I → 1; yılın içindeki boşluk ve kaybolan ikinci ayraç kabul ediliyor; saat alt satırdaysa oradan alınıyor |
| Mağaza "TuPKDV *54,55", "VLNIBO 5NA V D.", "Garanti BBVA" | test9, test10, test13 | İlk satırlar fişin üst kısmı değildi | Fiyatlı satırlar, vergi dairesi (V.D.), ":" içeren etiket satırları ve banka adları mağaza sayılmıyor |
| Uzaktan çekilen fotoğrafta ekran boş kaldı | test13 | OCR yalnızca 2 satır okudu | Toplam okunamazsa onay ekranı fişi düz, yakından ve gölgesiz yeniden çekmeyi öneriyor |

## Telefon testinde kalan hatalar (11.12.2026, 3. tur)

Aynı fotoğraflar telefonda emülatörden biraz farklı okunuyor, bu yüzden kurallar tek bir okumaya göre değil, hata türüne göre yazıldı. Ayrıca iki bağımsız inceleme yapıldı: Codex ayrıştırıcıyı satır satır inceledi, bir Claude alt ajanı 9 örnek fişten 1.092 bozuk varyant ve 32 elle yazılmış zor fişle ayrıştırıcıyı denedi.

| Hata | Görüldüğü yer | Neden | Çözüm |
| --- | --- | --- | --- |
| Mağaza "Ngz Rd Hal iteas", "pd Halitee", "Ad Ha)itrenE/ Me Kotu H828", "BEY0Gt U PROE ÉTEROL" | buruşuk A101, uzak Profiterol | Buruşuk ya da bulanık başlığı OCR harf harf yanlış okuyor; eski kural ilk harfli satırı mağaza sayıyordu | Okunaksız satır (kelime ortasında küçük-büyük harf karışımı, harf arasında rakam, ")" ya da "/" gibi işaretler) mağaza sayılmıyor ve alttaki sahip/adres satırına geçilmiyor. Alan boş kalıyor, altında "Mağaza adı net okunamadı" yazıyor |
| A101 bulunamadı | buruşuk A101 | Zincir adı "ni01 YENI", web adresi "al01.com" olarak okundu | Bilinen zincirler (A101, BİM, ŞOK, MİGROS, CARREFOURSA, …) üst satırlarda ve web adresinde bir harf hatasıyla aranıyor (`receipt_words.dart`) |
| "650 Kampanyal: Cig Kofte", "9650 …", "Yeşillik (Biuyük) Yo10" | Trendyol faturası | "%" → "6"/"96", "ı" → ":", "ü" → "iu"; KDV oranı "%10" → "Yo10" | Baştaki "650"/"9650" "%50" yapılıyor (ardından GR/KG gelmiyorsa); kelime sonundaki ":" "ı" oluyor; sık kelimeler sözlükle düzeltiliyor; "Yo10" gibi oranlar siliniyor → "%50 Kampanyalı Çiğ Köfte", "Yeşillik (Büyük)" |
| "HAVLC pAKET", "S 503s YOGUT", "FLISVERts 0SET", "1ZGARA KOFTE", "VEMEK" | A101, Cankurtaran, Balık | Bir-iki harf yanlış okunuyor | Kelime içindeki 0/1 → O/I; sözlükteki bir kelimeye 1 (7+ harfte 2) harf uzaklıktaysa doğru yazılışı alınıyor → "HAVLU PAKET", "S 503s YOĞURT", "ALIŞVERİŞ POŞET", "IZGARA KÖFTE", "YEMEK". İki kelimeye eşit yakınsa dokunulmuyor |
| KDV 2,22 okunmadı | buruşuk A101 (test2) | 2,22 TOPKDV satırının bir üstüne düştü, TOPKDV satırına toplam (208,00) kaydı | KDV toplamın 1/6'sından büyük olamaz (en çok %20); etiketin kendi tutarı olmazsa hemen üstteki tek başına tutar KDV sayılıyor ve ürün olarak alınmıyor |
| Uzak fotoğrafta ürün yok | test9 | Ürün adı hiç okunmadı, yalnızca "*600,00" var | Adı olmayan son fiyat kalemleri toplamla eşitliyorsa boş adlı ürün olarak geliyor; altında "Adı okunamadı" yazıyor |
| Saat okunmadı | test11, test12 | "19: 25", "SAAT 19 25" | İki noktadan sonraki boşluk ve SAAT satırında iki noktasız saat kabul ediliyor |
| NUTELLA, PASTEL, KARTON BARDAK, TOPKEK, KEDİ MAMASI, SAAT PİLİ ürün listesinden düştü | alt ajanın zor fişleri | TEL, KART, SAAT kelime içinde aranıyordu; TOPKDV ve KREDİ etiketleri çok gevşekti | Kelime sınırı; kısa etiketlerde (TOPLAM, KREDİ, NAKİT) harf sayısı aynı olmalı; TOPKDV'de 2 hata yalnızca KD veya DV duruyorsa |
| Önceki ürünler kayboldu | alt ajanın zor fişleri | Ürün adında TEL/SAAT varsa satır başlık sayılıp ürün başlangıcı ileri alınıyordu | Başlık satırları yalnızca ilk fiyattan önceyse sayılıyor |
| Toplam veya KDV yanlış | alt ajanın zor fişleri | GENEL TOPLAM, "TOPLAM KDV DAHİL", İSKONTO, KDV MATRAHI, "*87,50" → "187,50" | GENEL TOPLAM önceki TOPLAM'ın yerine geçiyor; "KDV DAHİL" toplam sayılıyor; İSKONTO indirim; MATRAH KDV değil; toplamın ilk rakamı atılınca kart ödemesine eşitse düzeltiliyor |
| Tarih boş ya da yanlış gün | alt ajanın varyantları | "l5/08/2026", "15/O8/2026", "28/I1/2026" | Tarih sayısının kenarındaki l, I ve O da rakam sayılıyor |
| Kısmi kart ödemesi toplamı değiştiriyordu; KDV etiketinin üstündeki ürün fiyatı KDV sanılıyordu; "TOPLAM KDV DAHİL" önceki TOPLAM'ı geçmiyordu; "KOVA" → "KOLA"; küçük harfli "ikea" mağaza sayılmıyordu | Codex'in bu turdaki değişiklikleri incelemesi | Yeni kurallar fazla genişti | Toplamdaki yıldız düzeltmesi yalnızca kart ödemesi ve kalemler aynı tutarı gösterirse yapılıyor; üstteki tutar ancak onsuz kalemler toplamı tutarsa KDV sayılıyor; "KDV DAHİL" toplamı geçerli; 4 harfli kelimelerde harf değişimi düzeltilmiyor, yalnızca eksik harf; tamamı küçük harfli ad okunaklı sayılıyor |

Alt ajanın denemesinde düzeltmeden sonra: tek hatalı varyantlarda tarih %94 → %96, KDV %92 → %96; 2-3 hatalı varyantlarda tarih %91 → %95, KDV %87 → %93. Elle yazılmış 32 zor fişten 27'si yanlış okunuyordu, şimdi 10'u beklenenden farklı. İkisi aslında daha doğru ("SAAT PILI" → "SAAT PİLİ", "SOK MARKETLER" → "ŞOK MARKETLER"), çoğu bilerek bırakıldı: "MARLBORO 20" sonundaki sayı KDV oranı sanılıp siliniyor, "CAFE: LİMAN" gibi ":" içeren satır mağaza sayılmıyor, son kullanma tarihi fiş tarihinden önce yazılmışsa o seçiliyor.

## İkinci telefon testinde bulunan hatalar (12.12.2026, 4. tur)

Bu turda telefondaki "Okunan metin" de ekran görüntüsüyle birlikte geldi. Metinler test olarak eklendi (`test/receipt_parser_test.dart`, "phone test texts"); kart ve onay numaraları sıfırlandı. Yeni fişler (test16, test17, test18) emülatörde okunup fotoğraf testine eklendi.

| Hata | Görüldüğü yer | Neden | Çözüm |
| --- | --- | --- | --- |
| Mağaza boş, oysa fişte "TAVURMA" yazıyor | test6 | Fişin üstünde bir peynir etiketi ve başka bir fiş (Beyoğlu Profiterol) vardı; mağaza yalnızca ilk 4 satırda aranıyordu | Tarih ve fiyatlardan önceki bütün satırlara bakılıyor. Sahip adı satırı ("ASLI KURTULUŞ": 2-3 büyük harfli kelime, bilinen bir adla başlıyor) bulunursa hemen üstündeki satır mağaza. OCR M harfini N okuduğu için "TAVURNA" çıkıyor |
| Mağaza sahibin adı ("SERİF MEHMET KARADENİZ"), tarih boş | test18 | "TARİHİ EYÜP GÜVEÇÇİSİ" içindeki "TARİH" tarih etiketi sanıldı; "06/11/ 2026" bölü işaretinden sonra boşluk vardı | TARİH yalnızca ayrı bir kelimeyse etiket; sahip adı kuralı mağazayı üstteki satırda buluyor; ayraçtan sonraki boşluk kabul ediliyor |
| Yalnızca "EROL USTA", devamı "PİDE VE GÜVEÇ SALONU" yok | test16 | Mağaza tek satır alınıyordu | Alttaki satırda işletme türü kelimesi (SALONU, PİDE, LOKANTASI, KEBAP, …) varsa ve sahip adı değilse ada ekleniyor. Adres ve sahip adı eklenmiyor |
| "KOŞEM P\|LAL" mağaza sayılmadı; "MI VSIM BALIK SOF RAST", "CANKUR TARAN SOSYAL TESİSLERI", "BEYOGL U PROFİTEROL" | test17, test12, test3, test7, test8 | "\|" işareti I yerine okundu; kelimeler bölündü; noktalı İ kayboldu | Harf arasındaki "\|" I oluyor; tek harf önceki kelimeye ekleniyor; iki parça birlikte sözlükteki bir kelimeyse birleşiyor; mağaza kelimeleri de sözlükle düzeltiliyor → "KOŞEM PİLAV", "MEVSİM BALIK SOFRASI", "CANKURTARAN SOSYAL TESİSLERİ", "BEYOĞLU PROFİTEROL" (uzak çekimde de) |
| Ürün adında "X18", "710", "S10" kaldı | test16, test17, test3 | %10 başka karakterlerle okundu | Ad sonundaki bozuk oran kalıbına X, 7 ve S eklendi |
| Ürün 648,08, fiş 640,00 | test16 (telefon) | 0 rakamı 8 okundu | KDV toplamla bir KDV oranında (%1, 8, 10, 18, 20) tutuyorsa toplam doğru kabul ediliyor; tek bir ürün tutarı yalnızca birbirine benzeyen rakamlarla (0-8, 0-6, 5-6, …) en çok 2 yerde farklıysa düzeltiliyor |
| 58,00 ve 29,50 kayboldu (ürünler 120,50) | buruşuk A101, test1 (telefon) | "X 14, 50 CI 58 00" satırında virgül boşluk okundu; "K29,50" fiyatın önüne harf geldi | Adet satırında "58 00" birim fiyatın tam katıysa tutar sayılıyor; tek başına fiyatın önündeki tek harf siliniyor |
| KDV 2,22 ürün sanıldı, 1,00 kayboldu (ürünler 209,22) | buruşuk A101, test2 (telefon) | Fiyat sütunu bir satır yukarı kaydı, "E1,00" önüne harf geldi | Aynı harf kuralıyla 1,00 okunuyor; KDV üstteki satırdan alınıyor; ürünler 208,00'i tutuyor |
| "800 gr + 400 gr" ürün adında yok | test14, test15 | Ürün adının ikinci satırı ayrı satır olarak okunup atılıyordu | Fiyatlı ürünün altındaki satır "(" ile başlıyor ya da ağırlık (GR, KG, ML, LT) içeriyorsa ve altında yeni ürünün adet satırı ya da toplamlar varsa ada ekleniyor. Böylece adı ve fiyatı ayrı satıra düşen sıradan fişler etkilenmiyor |
| İndirimli faturada ürün fiyatları faturadakinden farklı görünüyordu | test14, test15 | İndirim ürünlere dağıtılıp öyle gösteriliyordu | Ürünler faturadaki fiyatlarıyla geliyor; indirim ayrı bir alanda; kontrol satırı "Ürünler 674,00 − indirim 174,99 = 499,01 · Fiş toplamı 499,01" diyor. Ürüne göre bölüştürmede her ürünü alanlar öder, bu yüzden "Bölüştürmeye geç" denince indirim ürünlere fiyatlarına göre dağıtılıyor (ekranda bu not var) |
| "GÜVEN MARKET" → "GÜVEÇ MARKET"; "MİGROS / KADIKÖY ŞUBESİ / sahip adı" → şube adı mağaza oluyordu; kupon okunmayınca doğru ürün fiyatı (68,00) toplama (60,00) çevriliyordu; "MODEL 500 GR" önceki ürüne ekleniyordu; ürünler silinince indirim alanı "Bölüştürmeye geç"i engelliyordu | Codex'in bu turdaki değişiklikleri incelemesi | Yeni kurallar fazla genişti | Mağaza adında yalnızca OCR hatası izi olan kelimeler ("\|", kelime içinde rakam, Türkçe harfi olmayan büyük harfli kelime, birleşen parçalar) yakın sözlük kelimesine çevriliyor; şube satırı atlanıp üstündeki ad alınıyor; benzer rakam düzeltmesi yalnızca fark toplamın %5'inden küçükse yapılıyor; devam satırı "(" ya da ağırlıkla başlamalı; ürün kalmayınca indirim alanı gizleniyor |
| "Okunamadı" notları fark edilmiyordu | bütün fotoğraflar | Notlar gri ve küçüktü | Bir şey okunamadıysa ekranın üstünde uyarı simgeli kırmızı bir kutu çıkıyor; alanların altındaki notlar kırmızı. Alan doldurulunca not kayboluyor |

**Düzeltilemeyenler:** "TATLI" uzak çekimde "IAILI"/"JAILI", "HAVLU" buruşuk fişte "HAULC" okunuyor; iki harf yanlış olduğu için sözlük düzeltmiyor (gevşetmek "KOVA" → "KOLA" gibi yanlış düzeltmeler getiriyor). "KÖŞEM" telefonda "KOŞEM" okunuyor. "GÜVEÇTE MANTARLI PIL" ve "DUBAI ÇİKOLATALI PAS" fişte de böyle kısaltılmış (yazarkasa ürün adını 20 karakterde kesiyor). Çok uzak çekimde (test13) telefon hiçbir şey okuyamadı.

## Okunaksız ürün adları, adet ve yeniden çekme (12.12.2026, 5. tur)

| Konu | Neden | Çözüm |
| --- | --- | --- |
| A101'de "ÜLKER CtK 3OF 36", "HCI", "SOTES 503s YOĞURT" gibi anlamsız ürün adları | Buruşuk fişte OCR harfleri yanlış okuyor; ürün adlarında mağaza adındaki gibi bir okunaklılık kontrolü yoktu | Ad kelime kelime kontrol ediliyor. Kelime ortasında büyük harf ("CtK") ya da birim/kod olmayan harf-rakam karışımı ("3OF", "503s") gürültü sayılıyor. Bütün kelimeler gürültüyse ad boş kalıyor ve "Adı okunamadı" yazıyor; bir kısmı gürültüyse ad kalıyor ve altında kırmızı "Yanlış okunmuş olabilir, kontrol et" yazıyor. "1500G", "4X10", "CR2032", "gr" gibi birimler ve kodlar gürültü sayılmıyor |
| "HAVLC PAKET" sözlükle "HAVLU PAKET" yapılıyordu, oysa fişte "HAVUÇ PAKET" yazıyor | Sözlükte HAVUÇ yoktu; sözlük emin ama yanlış bir düzeltme yaptı | HAVUÇ eklendi. "HAVLC" artık iki kelimeye de bir harf uzaklıkta olduğu için değiştirilmiyor, "kontrol et" notu alıyor. Sözlük iki kelime arasında kararsızsa düzeltmiyor |
| A101'de tarih 10.12.2025, doğrusu 10.12.2026 | Üstteki TARİH satırında yıl buruşukluktan okunmuyor; alttaki banka satırında 6'nın üstü silik basılmış, OCR 5 okuyor. Fotoğraf testindeki beklenen değer de yanlışlıkla 2025 yazılmıştı | Yıl tahmin edilmiyor. Okunan tarih 30 günden eskiyse onay ekranında kırmızı "Bu tarih 30 günden eski. Yılı kontrol et." notu çıkıyor. Test beklentisi 2026 yapıldı; gerçek tarih doğruluğu 14/18 |
| Adet bilgisi kayboluyordu ("9Adt X *25,00" → yalnızca ÇAY 225,00) | Adet satırı yalnızca tutar için okunuyordu | Tam sayı adet (2 ve üstü) ürünle birlikte tutuluyor; tutar adedin tam katıysa onay ekranında tutarın altında "9 × 25,00 ₺" yazıyor ve bölüştürmeye ad "ÇAY (9 adet)" olarak geçiyor. Kilo ("0,750 KG") adet sayılmıyor. Adede göre bölüştürme (kişi başına adet) model ve bölüştürme kodunu değiştirmeyi gerektirdiği için ekibe öneri olarak bırakıldı |
| Uzak ve bulanık fotoğraflar | Fotoğraf kötüyse kural düzeltemez | Kamera ekranında çekim ipuçları var (tek başına, düz, tam üstten, yakından, gölgesiz). Toplam okunamazsa onay ekranındaki kırmızı kutuda "Yeniden çek" düğmesi var; kamera ekranına döner |

Bu değişikliklerden sonra 18 fotoğrafta, 9 örnek fişte ve 11 telefon metninde doğru okunan hiçbir ürün adı boşaltılmadı ya da işaretlenmedi; gürültü testi (1.092 varyant) ve 32 zor fiş öncekiyle aynı sonucu verdi.

**Hâlâ yakalanamayan:** "IAILI" (TATLI) ve "HAULC" (HAVUÇ) düzgün büyük harfle yazılmış, iki harfi yanlış kelimeler. Kelimenin kendisinde hata izi yok; bunları işaretlemek için iki harf uzaklığa bakmak gerekiyor, bu da "ÇORBA", "TAVA", "PAKETİ" gibi doğru adları da işaretliyordu. Bu yüzden işaretlenmiyorlar.

**ML Kit Document Scanner değerlendirmesi:** Paket mevcut paketlerle çakışmadan eklenebiliyor (yalnızca bir paket ekleniyor), ama eklenmedi: yalnızca Android'de ve Google Play hizmetleri olan telefonlarda çalışıyor (iOS ve Huawei'de yok), ilk kullanımda tarayıcı modülünü internetten indiriyor (uygulama çevrimdışı çalışacak şekilde tasarlandı), kendi ekranı uygulamanın temasına uymuyor ve otomatik testle denenemiyor. En büyük faydası fişi kırpmak; kırpıp büyütmenin okumayı iyileştirmediği daha önce denendi (aşağıda). Yerine çekim ipuçları ve "Yeniden çek" düğmesi eklendi.

**Denenip bırakılan:** Uzak fotoğraflar için fişi fotoğraftan kesip büyüterek ikinci kez OCR'dan geçirmek denendi. Satır sayısı ve güven puanı neredeyse değişmedi (test13'te 2 satırdan 4'e çıktı) ve fiş başına 2–4 saniye ekledi. Sorun çözünürlük değil bulanıklık olduğu için uygulamaya eklenmedi.

**OCR'ın kendi sınırı:** test13 (çok uzak) ve test9'un üst kısmında okunacak metin yok; buruşuk A101'de bir ürünün adı (119,50 TL) telefonda "HCI" diye okundu, emülatörde hiç okunmadı. Bunlar kuralla düzeltilemez; uygulama alanı boş bırakıp nedenini yazıyor.

## Çekim koşulları

## Hata çıkınca ne yapılır?

1. Hatalı fişin `.txt` dosyası klasörde kalır; böylece hata bir test olarak durur.
2. Hatanın nedeni yazılır: OCR metni yanlış mı okudu (ör. `TOPLAM` yerine `T0PLAM`), yoksa metin doğru ama ayrıştırıcı mı yanlış eşleştirdi?
3. Ayrıştırıcı hatasıysa `lib/utils/receipt_parser.dart` düzeltilir ve `test/receipt_parser_test.dart`'a o duruma özel bir test eklenir. Diğer bütün fişlerin testleri de geçmeye devam etmeli.
4. OCR hatasıysa (metin hiç okunmamış) çekim önerisi yazılır: daha iyi ışık, fişi düzleştirme, tam üstten çekim. Bu öneriler kullanıcı testinde ve demo videosunda kullanılır.

## Bilinen sınırlar

- Ayrıştırma kural tabanlıdır (düzenli ifadeler). Kural dışı fiş düzenleri (ör. restoran adisyonları, el yazısı) okunamayabilir; bu durumda onay ekranı alanları boş açar ve kullanıcı elle doldurur.
- İndirim satırları kalem olarak alınmaz. Kalemler − indirim fiş toplamını tutuyorsa indirim onay ekranında ayrı gösterilir ve bölüştürmede kalemlere tutarları oranında dağıtılır; tutmuyorsa onay ekranı uyarı verir.
- Fotoğrafta fişin üstünde başka bir kâğıt (etiket, başka fiş) varsa onun yazısı da okunur. Fişte sahip adı satırı varsa mağaza yine bulunur (test6); yoksa yanlış satır seçilebilir. Fişi tek başına çekmek en iyisidir.
- Sahip adı yalnızca `receiptFirstNames` listesindeki adlarla tanınır. Mağaza kelimeleri ve semt adları da `receipt_words.dart`'taki sözlükten düzeltilir; listede olmayan bir ad okunduğu gibi kalır.
- Çok buruşuk fişte mağaza adı ve bazı ürün adları okunamaz (test1, test2). Bilinen bir zincirse adı zincir listesinden bulunur, değilse alan boş kalır. Tutarı okunan ama adı okunamayan ürün boş adla ve "Adı okunamadı" notuyla gelir.
- Sözlük düzeltmesi yalnızca `lib/utils/receipt_words.dart`'taki kelimelerde çalışır. Sık yanlış okunan bir kelime görülürse oraya eklenir. Sözlük büyüdükçe yanlış düzeltme riski de artar (HAVLC → HAVLU örneği): yalnızca fişlerde sık geçen kelimeler eklenmeli, eklenen her kelimeden sonra testler çalıştırılmalı.
- Bazı sözlük kelimeleri (CANKURTARAN, EYÜP, PROFİTEROL, GÜVEÇÇİSİ) test fişlerinde görüldüğü için eklendi. Kurallar geneldir, ama eşikler 11 fişe göre ayarlandı; yeni fişlerde mağaza ve ürün adı doğruluğu daha düşük çıkabilir.
- Çok uzaktan veya bulanık çekilen fotoğrafta (test9, test13) OCR çok az satır okur; bu bir ayrıştırma hatası değildir.
- ML Kit yalnızca Latin alfabesi modeliyle çalışır ve cihaz üzerinde çalışır; internet gerekmez.
