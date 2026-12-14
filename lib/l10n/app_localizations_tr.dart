// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'CoTab';

  @override
  String get homeWelcome => 'CoTab\'e hoş geldin!';

  @override
  String get homeNoGroups => 'Henüz hiçbir gruba üye değilsin.';

  @override
  String get signInTitle => 'Giriş yap';

  @override
  String get signUpTitle => 'Hesap oluştur';

  @override
  String get signUpButton => 'Kayıt ol';

  @override
  String get noAccountSignUp => 'Hesabın yok mu? Kayıt ol';

  @override
  String get forgotPassword => 'Şifreni mi unuttun?';

  @override
  String passwordResetSent(String email) {
    return '$email adresine şifre sıfırlama e-postası gönderdik.';
  }

  @override
  String get signOutTooltip => 'Çıkış yap';

  @override
  String get appTagline =>
      'Ortak harcamalar, alışveriş ve ev işleri tek yerde.';

  @override
  String get darkModeTooltip => 'Koyu mod';

  @override
  String get lightModeTooltip => 'Açık mod';

  @override
  String get nameLabel => 'Ad';

  @override
  String get emailLabel => 'E-posta';

  @override
  String get passwordLabel => 'Şifre';

  @override
  String get confirmPasswordLabel => 'Şifreyi tekrar gir';

  @override
  String get nameRequired => 'Lütfen adını yaz.';

  @override
  String get emailRequired => 'Lütfen e-posta adresini yaz.';

  @override
  String get emailInvalid => 'Lütfen geçerli bir e-posta adresi yaz.';

  @override
  String get passwordRequired => 'Lütfen şifreni yaz.';

  @override
  String get passwordTooShort => 'Şifre en az 6 karakter olmalı.';

  @override
  String get passwordsDoNotMatch => 'Şifreler eşleşmiyor.';

  @override
  String get authErrorInvalidEmail => 'Bu e-posta adresi geçerli değil.';

  @override
  String get authErrorWrongCredentials => 'E-posta ya da şifre yanlış.';

  @override
  String get authErrorEmailInUse => 'Bu e-posta adresiyle zaten bir hesap var.';

  @override
  String get authErrorWeakPassword => 'Bu şifre çok zayıf.';

  @override
  String get authErrorNetwork => 'İnternet bağlantısı yok. Lütfen tekrar dene.';

  @override
  String get authErrorTooManyRequests =>
      'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';

  @override
  String get authErrorUnknown => 'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get homeCreateGroup => 'Yeni grup';

  @override
  String get joinGroupTitle => 'Gruba katıl';

  @override
  String get createGroupTitle => 'Grup oluştur';

  @override
  String get groupNameLabel => 'Grup adı';

  @override
  String get groupNameRequired => 'Lütfen grup adını yaz.';

  @override
  String get groupTypeLabel => 'Ne tür bir grup?';

  @override
  String get groupTypeHome => 'Ev';

  @override
  String get groupTypeTrip => 'Seyahat';

  @override
  String get createGroupButton => 'Oluştur';

  @override
  String get inviteCodeLabel => 'Davet kodu';

  @override
  String get inviteCodeInvalidLength => 'Lütfen 6 karakterlik kodu yaz.';

  @override
  String get joinGroupHint => 'Davet kodunu gruptaki birinden iste.';

  @override
  String get joinGroupButton => 'Katıl';

  @override
  String get joinErrorInvalidCode => 'Bu kodla bir grup bulunamadı.';

  @override
  String get errorNoInternet => 'İnternet bağlantısı yok. Lütfen tekrar dene.';

  @override
  String get errorUnknown => 'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get inviteCodeShareHint =>
      'Arkadaşların katılabilsin diye bu kodu paylaş.';

  @override
  String get inviteCodeCopy => 'Kodu kopyala';

  @override
  String get inviteCodeCopied => 'Davet kodu kopyalandı.';

  @override
  String get membersTitle => 'Üyeler';

  @override
  String get memberRoleAdmin => 'Yönetici';

  @override
  String get addExpenseTitle => 'Harcama ekle';

  @override
  String get expenseTitleLabel => 'Başlık';

  @override
  String get expenseTitleRequired => 'Lütfen bir başlık yaz.';

  @override
  String get amountLabel => 'Tutar (₺)';

  @override
  String get amountInvalid => 'Lütfen geçerli bir tutar yaz, ör. 250,50.';

  @override
  String get paidByLabel => 'Ödeyen';

  @override
  String get categoryLabel => 'Kategori';

  @override
  String get categoryFood => 'Yemek ve market';

  @override
  String get categoryRent => 'Kira';

  @override
  String get categoryBills => 'Faturalar';

  @override
  String get categoryTransport => 'Ulaşım';

  @override
  String get categoryOther => 'Diğer';

  @override
  String get expenseDateLabel => 'Tarih';

  @override
  String get splitLabel => 'Nasıl bölüşülsün?';

  @override
  String get splitEqual => 'Eşit';

  @override
  String get splitPercentage => 'Yüzde';

  @override
  String get splitExact => 'Tutar';

  @override
  String splitPercentTotal(int total) {
    return 'Toplam: %$total / %100';
  }

  @override
  String splitExactTotal(String total, String amount) {
    return 'Toplam: $total / $amount';
  }

  @override
  String get splitErrorNobody => 'En az bir kişi seç.';

  @override
  String get splitErrorPercent => 'Yüzdelerin toplamı 100 olmalı.';

  @override
  String get splitErrorExact =>
      'Tutarların toplamı harcama tutarına eşit olmalı.';

  @override
  String get saveExpenseButton => 'Harcamayı kaydet';

  @override
  String get expensesTitle => 'Harcamalar ve ödemeler';

  @override
  String get expensesDeleteHint =>
      'Düzenlemek için harcamaya dokun, silmek için satıra basılı tut.';

  @override
  String get noExpenses =>
      'Henüz harcama yok. İlkini eklemek için \"Harcama ekle\"ye dokun.';

  @override
  String expensePaidBy(String name, String date) {
    return '$name ödedi · $date';
  }

  @override
  String get unknownMember => 'Bilinmeyen';

  @override
  String balanceGetsBack(String amount) {
    return '$amount alacaklı';
  }

  @override
  String balanceOwes(String amount) {
    return '$amount borçlu';
  }

  @override
  String get balanceSettled => 'hesap kapalı';

  @override
  String get deleteExpenseTitle => 'Bu harcama silinsin mi?';

  @override
  String deleteExpenseMessage(String title) {
    return '\"$title\" gruptaki herkes için silinecek.';
  }

  @override
  String get deleteButton => 'Sil';

  @override
  String get cancelButton => 'Vazgeç';

  @override
  String get expenseDeleted => 'Harcama silindi.';

  @override
  String get scanReceiptTitle => 'Fiş tara';

  @override
  String get receiptCameraHint =>
      'Fişin fotoğrafını çek veya galeriden seçip metnini okumayı dene.';

  @override
  String get receiptPhotoTips =>
      'İyi bir fotoğraf için:\n• Fişi tek başına düz bir yere koy.\n• Tam üstten ve yakından çek; fiş fotoğrafı doldursun.\n• Gölge ve parlama olmasın.';

  @override
  String get receiptTakePhoto => 'Fotoğraf çek';

  @override
  String get receiptChooseFromGallery => 'Galeriden seç';

  @override
  String get receiptChooseAnother => 'Başka fotoğraf seç';

  @override
  String get receiptGalleryPermissionError =>
      'Fotoğraf izni verilmedi. Cihaz ayarlarından izin verip tekrar dene.';

  @override
  String get receiptGalleryUnavailable =>
      'Fotoğraf galerisi açılamadı. Lütfen tekrar dene.';

  @override
  String get receiptCameraPermissionError =>
      'Kamera izni verilmedi. Cihaz ayarlarından izin verip tekrar dene.';

  @override
  String get receiptCameraUnavailable =>
      'Kamera açılamadı. Cihazın kamerasını kontrol edip tekrar dene.';

  @override
  String get receiptPreviewTitle => 'Fiş fotoğrafı';

  @override
  String get receiptImageError =>
      'Fotoğraf gösterilemedi. Lütfen başka bir fotoğraf seç veya yeniden çek.';

  @override
  String get receiptRetake => 'Yeniden çek';

  @override
  String get receiptReadText => 'Metni oku';

  @override
  String get receiptOcrError => 'Fiş metni okunamadı. Lütfen tekrar dene.';

  @override
  String get receiptRecognizedText => 'Okunan metin';

  @override
  String get receiptNoText =>
      'Metin bulunamadı. Daha net bir fotoğrafla tekrar dene.';

  @override
  String get settleUpTitle => 'Hesaplaşma';

  @override
  String get settleUpHint => 'Herkesin hesabını en az ödemeyle kapatır.';

  @override
  String get allSettledUp => 'Herkesin hesabı kapalı.';

  @override
  String get markAsPaid => 'Ödendi';

  @override
  String get recordPaymentTitle => 'Ödemeyi kaydet';

  @override
  String paymentTooHigh(String amount) {
    return 'Tutar en fazla $amount olabilir.';
  }

  @override
  String get saveButton => 'Kaydet';

  @override
  String get paymentSaved => 'Ödeme kaydedildi.';

  @override
  String paymentLabel(String date) {
    return 'Ödeme · $date';
  }

  @override
  String get deletePaymentTitle => 'Bu ödeme silinsin mi?';

  @override
  String get deletePaymentMessage =>
      'Bakiyeler bu ödemeden önceki haline döner.';

  @override
  String get paymentDeleted => 'Ödeme silindi.';

  @override
  String get editExpenseTitle => 'Harcamayı düzenle';

  @override
  String get saveChangesButton => 'Değişiklikleri kaydet';

  @override
  String get expenseUpdated => 'Harcama güncellendi.';

  @override
  String get splitItems => 'Kalem';

  @override
  String get addItemButton => 'Kalem ekle';

  @override
  String get itemNameLabel => 'Ürün';

  @override
  String get removeItemTooltip => 'Kalemi sil';

  @override
  String get itemWhoHadIt => 'Kimler aldı?';

  @override
  String get itemsPerPerson => 'Kişi başı';

  @override
  String get splitErrorNoItems => 'En az bir kalem ekle.';

  @override
  String get splitErrorItem =>
      'Her kalemin adı, tutarı ve en az bir kişisi olmalı.';

  @override
  String get splitErrorItemsTotal =>
      'Kalemlerin toplamı harcama tutarına eşit olmalı.';

  @override
  String get offlineShowingSavedData =>
      'Çevrimdışısın — kayıtlı veriler gösteriliyor';

  @override
  String get receiptReviewTitle => 'Fişi kontrol et';

  @override
  String get receiptStoreLabel => 'Mağaza';

  @override
  String get receiptTotalLabel => 'Toplam (₺)';

  @override
  String receiptVat(String amount) {
    return 'KDV: $amount';
  }

  @override
  String get receiptItemsTitle => 'Ürünler';

  @override
  String get receiptAddItem => 'Ürün ekle';

  @override
  String get receiptItemNameRequired => 'Ürün adını yaz.';

  @override
  String get receiptItemAmountInvalid => 'Geçerli bir tutar yaz.';

  @override
  String receiptItemsTotal(String itemsTotal, String total) {
    return 'Ürünler: $itemsTotal · Fiş toplamı: $total';
  }

  @override
  String get receiptTotalsMatch =>
      'Ürünlerin toplamı fiş toplamıyla eşleşiyor.';

  @override
  String get receiptTotalsMismatch =>
      'Ürünlerin toplamı fiş toplamıyla eşleşmiyor. Ürünleri veya toplamı düzelt.';

  @override
  String get receiptTotalNotRead =>
      'Fişin toplamı okunamadı. Daha iyi sonuç için fişi düz bir yere koyup yakından ve gölgesiz yeniden çekebilir ya da bilgileri kendin girebilirsin.';

  @override
  String get receiptStoreNotRead =>
      'Mağaza adı net okunamadı, kendin yazabilirsin.';

  @override
  String get receiptDateNotRead => 'Tarih okunamadı, bugünün tarihi seçildi.';

  @override
  String get receiptItemNameNotRead => 'Adı okunamadı';

  @override
  String get receiptCheckWarning =>
      'Bazı bilgiler okunamadı. Kırmızı notlu alanları kontrol et.';

  @override
  String get receiptDiscountLabel => 'İndirim (₺)';

  @override
  String receiptItemsAfterDiscount(
    String itemsTotal,
    String discount,
    String paid,
    String total,
  ) {
    return 'Ürünler: $itemsTotal − indirim: $discount = $paid · Fiş toplamı: $total';
  }

  @override
  String get receiptDiscountNote =>
      'Bölüştürmede indirim, ürünlere fiyatlarına göre dağıtılır.';

  @override
  String get receiptCopyTestReport => 'Test raporunu kopyala';

  @override
  String get receiptTestReportQuestion =>
      'Bütün alanları fişle karşılaştırdın mı? Rapor, bu ekrandaki değerleri doğru cevap olarak kaydeder.';

  @override
  String get receiptTestReportUnknown =>
      'Boş ve kırmızı notlu alanlar doğru cevap değil, bilinmiyor olarak kaydedilir.';

  @override
  String get receiptTestReportConfirm => 'Kontrol ettim, kopyala';

  @override
  String get receiptTestReportCopied => 'Test raporu kopyalandı.';

  @override
  String get receiptItemNameCheck => 'Yanlış okunmuş olabilir, kontrol et';

  @override
  String get receiptDateOld => 'Bu tarih 30 günden eski. Yılı kontrol et.';

  @override
  String receiptItemQuantity(int count, String unitPrice) {
    return '$count × $unitPrice';
  }

  @override
  String receiptItemNameWithQuantity(String name, int count) {
    return '$name ($count adet)';
  }

  @override
  String get receiptNoItems =>
      'Ürün bulunamadı. Ürün ekleyebilir ya da devam edip toplamı eşit bölüşebilirsin.';

  @override
  String get receiptContinueButton => 'Bölüştürmeye geç';

  @override
  String get viewReceiptButton => 'Fişi gör';

  @override
  String get receiptPhotoTitle => 'Fiş';

  @override
  String get receiptPhotoMissing => 'Fiş fotoğrafı bu telefonda yok.';

  @override
  String get receiptAttached => 'Fiş fotoğrafı var';

  @override
  String get shoppingListTitle => 'Alışveriş listesi';

  @override
  String get addShoppingItemButton => 'Ürün ekle';

  @override
  String get shoppingItemNameLabel => 'Ne lazım?';

  @override
  String get shoppingItemNameEmpty => 'Lütfen alınacak şeyi yaz.';

  @override
  String get shoppingListEmpty => 'Liste boş. Evin ihtiyaçlarını ekle.';

  @override
  String get shoppingListHint =>
      'Alındı işaretlemek için dokun, silmek için basılı tut.';

  @override
  String get shoppingToBuyTitle => 'Alınacaklar';

  @override
  String get shoppingBoughtTitle => 'Alınanlar';

  @override
  String get shoppingAllBought => 'Her şey alındı.';

  @override
  String shoppingAddedBy(String name) {
    return 'Ekleyen: $name';
  }

  @override
  String shoppingBoughtBy(String name) {
    return 'Alan: $name';
  }

  @override
  String get deleteShoppingItemTitle => 'Ürün silinsin mi?';

  @override
  String deleteShoppingItemMessage(String name) {
    return '\"$name\" gruptaki herkes için listeden kaldırılacak.';
  }

  @override
  String get shoppingItemDeleted => 'Ürün silindi';

  @override
  String get shoppingAddAsExpense => 'Harcama olarak ekle';

  @override
  String get shoppingInExpenses => 'harcamalarda';

  @override
  String get shoppingExpenseSaved => 'Alınan ürünler harcama olarak eklendi.';

  @override
  String get choresTitle => 'Nöbetler';

  @override
  String get addChoreTitle => 'Nöbet ekle';

  @override
  String get choresEmpty =>
      'Henüz nöbet yok. \"Çöpü çıkar\" gibi bir nöbet ekleyin ve sırayla yapın.';

  @override
  String get choresHint => 'Silmek için nöbete basılı tut.';

  @override
  String get choreEveryDay => 'Her gün';

  @override
  String get choreEveryWeek => 'Her hafta';

  @override
  String get choreEveryTwoWeeks => '2 haftada bir';

  @override
  String choreEveryNDays(int days) {
    return '$days günde bir';
  }

  @override
  String choreNowTurn(String name) {
    return 'Şimdi: $name';
  }

  @override
  String choreNextTurn(String name, String date) {
    return 'Sonra: $name, $date itibarıyla';
  }

  @override
  String get choreYou => 'Sen';

  @override
  String get choreDoneButton => 'Yaptım';

  @override
  String get choreUndoButton => 'Geri al';

  @override
  String get choreMarkedDone => 'Eline sağlık! Yapıldı olarak işaretlendi.';

  @override
  String get choreNameLabel => 'Nöbet';

  @override
  String get choreErrorName => 'Lütfen nöbete bir ad ver.';

  @override
  String get choreFrequencyLabel => 'Tekrar';

  @override
  String get choreWhoTitle => 'Kimler sırayla yapacak?';

  @override
  String get choreWhoHint =>
      'Sıra, kişileri işaretlediğin sırayla gider. Bugün 1 numarayla başlar.';

  @override
  String get choreErrorNoMembers => 'En az bir kişi işaretle.';

  @override
  String get deleteChoreTitle => 'Nöbet silinsin mi?';

  @override
  String deleteChoreMessage(String name) {
    return '\"$name\" gruptaki herkes için silinecek.';
  }

  @override
  String get choreReminderChannel => 'Nöbet hatırlatmaları';

  @override
  String get choreReminderTitle => 'Bugün sıra sende';

  @override
  String choreReminderBody(String name) {
    return '$name';
  }

  @override
  String get inviteQrTitle => 'QR kodla davet et';

  @override
  String get inviteQrHint =>
      'Arkadaşın \"Gruba katıl\" ekranını açıp bu kodu okutsun.';

  @override
  String get closeButton => 'Kapat';

  @override
  String get scanInviteButton => 'QR kodu okut';

  @override
  String get scanInviteTitle => 'Grubun QR kodunu okut';

  @override
  String get scanInviteHint =>
      'Kamerayı arkadaşının telefonundaki QR koda tut.';

  @override
  String get scanInviteWrongCode => 'Bu bir CoTab daveti değil.';

  @override
  String get scanInviteCameraError =>
      'Kamera açılamadı. Kamera iznini ver ya da kodu elle yaz.';
}
