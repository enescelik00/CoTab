# Kullanıcı Testi Planı

Sorumlu: Enes Yahya Bodur · Faz 3 görevi: "3–5 kişilik gerçek kullanıcı testi" · Kapsam dokümanındaki ölçüt: "Temel ekran ve işlemlerin ekip dışından kullanıcıların denemeleriyle kontrol edilmesi."

## Amaç

Ekip dışından 3–5 kişinin CoTab'ın temel işlemlerini yardım almadan yapıp yapamadığını görmek, takıldıkları yerleri bulmak ve özellik dondurmadan (25 Aralık) önce düzeltmek.

## Katılımcılar

- 3–5 kişi, ekip dışından; tercihen öğrenci evinde yaşayan veya arkadaşlarıyla seyahat eden kişiler (hedef kitle).
- En az 1 kişi daha önce Splitwise benzeri bir uygulama kullanmamış olsun.
- Katılımcıların adı rapora yazılmaz; "K1, K2, …" diye kodlanır.

## Hazırlık (test gününden önce)

- [ ] Kararlı APK (bkz. `docs/Surum_Cikarma.md`) iki Android telefona kurulu.
- [ ] Testi yöneten kişinin telefonunda bir test hesabı ve 2 üyeli bir "Test Evi" grubu hazır; davet kodu not edilmiş.
- [ ] Katılımcı için ikinci telefonda boş, kayıtlı olmayan uygulama.
- [ ] 2 gerçek market fişi (biri kısa, biri 5+ kalemli).
- [ ] Bu dokümanın çıktısı veya telefonda açık hâli; süre için kronometre.

## Oturum akışı (kişi başı ~20 dakika)

1. **Giriş (2 dk):** "Uygulamayı test ediyoruz, sizi değil. Düşündüklerinizi sesli söyleyin." Ekran kaydı için izin istenir.
2. **Görevler (12 dk):** aşağıdaki görevler sırayla, ipucu verilmeden okunur. Katılımcı 3 dakikada bitiremezse görev "yardımla" diye işaretlenip geçilir.
3. **Anket (4 dk):** aşağıdaki sorular.
4. **Kapanış (2 dk):** "En çok neyi beğendiniz, neyi değiştirirdiniz?"

## Görevler

| # | Görev (katılımcıya okunur) | Başarı ölçütü |
| --- | --- | --- |
| G1 | Uygulamaya kaydolun. | Ana ekrana geçti |
| G2 | Size verilen davet koduyla "Test Evi" grubuna katılın. | Grup listede görünüyor |
| G3 | Dün markete 150 TL verdiniz; bu harcamayı herkes arasında eşit bölün. | Harcama listede, bakiyeler doğru |
| G4 | Elektrik faturasını (300 TL) siz %60, ev arkadaşınız %40 ödeyecek şekilde ekleyin. | Paylar 180 / 120 |
| G5 | Elinizdeki fişi tarayın, okunan bilgileri kontrol edin ve harcama olarak kaydedin. | Toplam ve tarih doğru, harcama kaydedildi |
| G6 | Fişteki bir ürünü (ör. çikolata) yalnızca size ait olacak şekilde ayarlayın. | O kalemin payı yalnız katılımcıda |
| G7 | Kime ne kadar borçlu olduğunuzu bulun ve borcunuzu ödediğinizi kaydedin. | Ödeme kaydedildi, bakiye sıfırlandı |
| G8 | Uygulamayı karanlık moda geçirin. | Koyu tema açıldı |

## Gözlem formu (her katılımcı için doldurulur)

| Görev | Bitti mi? (evet / yardımla / hayır) | Süre | Takıldığı yer, söylediği |
| --- | --- | --- | --- |
| G1 | | | |
| G2 | | | |
| G3 | | | |
| G4 | | | |
| G5 | | | |
| G6 | | | |
| G7 | | | |
| G8 | | | |

## Anket (1 = kesinlikle katılmıyorum, 5 = kesinlikle katılıyorum)

1. Uygulamayı kullanmak kolaydı.
2. Harcama eklemek hızlıydı.
3. Fiş taramanın okuduğu bilgileri kontrol edip düzeltmek kolaydı.
4. Kimin kime ne kadar borçlu olduğunu kolayca anladım.
5. Ekranlar ve yazılar anlaşılırdı.
6. Ev arkadaşlarımla bu uygulamayı kullanırdım.
7. (Açık uçlu) Sizi en çok zorlayan şey neydi?
8. (Açık uçlu) Uygulamada olmasını istediğiniz bir şey var mı?

## Sonuç raporu

Test bitince bu bölüm doldurulur ve final raporuna eklenir.

| Görev | Başarı oranı (bitti / katılımcı) | Ortalama süre | En sık sorun |
| --- | --- | --- | --- |
| G1–G8 | | | |

Anket ortalamaları: S1 __ · S2 __ · S3 __ · S4 __ · S5 __ · S6 __

**Bulunan sorunlar ve yapılan düzeltmeler:**

| # | Sorun | Kaç kişi yaşadı | Önem (yüksek/orta/düşük) | Düzeltme (PR) |
| --- | --- | --- | --- | --- |
| 1 | | | | |

Kural: 25 Aralık'tan sonra yalnızca hata düzeltmesi yapılır. Yeni özellik isteyen bulgular rapora "gelecek çalışma" olarak yazılır.
