// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'CoTab';

  @override
  String get homeWelcome => 'Welcome to CoTab!';

  @override
  String get homeNoGroups => 'You are not in any group yet.';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signUpTitle => 'Create an account';

  @override
  String get signUpButton => 'Sign up';

  @override
  String get noAccountSignUp => 'Don\'t have an account? Sign up';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String passwordResetSent(String email) {
    return 'We sent a password reset email to $email.';
  }

  @override
  String get signOutTooltip => 'Sign out';

  @override
  String get appTagline => 'Shared expenses, shopping and chores in one place.';

  @override
  String get darkModeTooltip => 'Dark mode';

  @override
  String get lightModeTooltip => 'Light mode';

  @override
  String get nameLabel => 'Name';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get nameRequired => 'Please enter your name.';

  @override
  String get emailRequired => 'Please enter your email.';

  @override
  String get emailInvalid => 'Please enter a valid email.';

  @override
  String get passwordRequired => 'Please enter your password.';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get authErrorInvalidEmail => 'This email address is not valid.';

  @override
  String get authErrorWrongCredentials => 'Email or password is wrong.';

  @override
  String get authErrorEmailInUse =>
      'An account with this email already exists.';

  @override
  String get authErrorWeakPassword => 'This password is too weak.';

  @override
  String get authErrorNetwork => 'No internet connection. Please try again.';

  @override
  String get authErrorTooManyRequests =>
      'Too many attempts. Please wait a bit and try again.';

  @override
  String get authErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get homeCreateGroup => 'New group';

  @override
  String get joinGroupTitle => 'Join a group';

  @override
  String get createGroupTitle => 'Create a group';

  @override
  String get groupNameLabel => 'Group name';

  @override
  String get groupNameRequired => 'Please enter a group name.';

  @override
  String get groupTypeLabel => 'What kind of group is it?';

  @override
  String get groupTypeHome => 'Home';

  @override
  String get groupTypeTrip => 'Trip';

  @override
  String get createGroupButton => 'Create';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String get inviteCodeInvalidLength => 'Please enter the 6-character code.';

  @override
  String get joinGroupHint => 'Ask someone in the group for the invite code.';

  @override
  String get joinGroupButton => 'Join';

  @override
  String get joinErrorInvalidCode => 'No group found with this code.';

  @override
  String get errorNoInternet => 'No internet connection. Please try again.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get inviteCodeShareHint => 'Share this code so your friends can join.';

  @override
  String get inviteCodeCopy => 'Copy code';

  @override
  String get inviteCodeCopied => 'Invite code copied.';

  @override
  String get membersTitle => 'Members';

  @override
  String get memberRoleAdmin => 'Admin';

  @override
  String get addExpenseTitle => 'Add expense';

  @override
  String get expenseTitleLabel => 'Title';

  @override
  String get expenseTitleRequired => 'Please enter a title.';

  @override
  String get amountLabel => 'Amount (₺)';

  @override
  String get amountInvalid => 'Please enter a valid amount, e.g. 250,50.';

  @override
  String get paidByLabel => 'Paid by';

  @override
  String get categoryLabel => 'Category';

  @override
  String get categoryFood => 'Food & groceries';

  @override
  String get categoryRent => 'Rent';

  @override
  String get categoryBills => 'Bills';

  @override
  String get categoryTransport => 'Transport';

  @override
  String get categoryOther => 'Other';

  @override
  String get expenseDateLabel => 'Date';

  @override
  String get splitLabel => 'How should it be split?';

  @override
  String get splitEqual => 'Equal';

  @override
  String get splitPercentage => 'Percent';

  @override
  String get splitExact => 'Amount';

  @override
  String splitPercentTotal(int total) {
    return 'Total: $total% of 100%';
  }

  @override
  String splitExactTotal(String total, String amount) {
    return 'Total: $total of $amount';
  }

  @override
  String get splitErrorNobody => 'Choose at least one person.';

  @override
  String get splitErrorPercent => 'The percentages must add up to 100.';

  @override
  String get splitErrorExact => 'The amounts must add up to the total.';

  @override
  String get saveExpenseButton => 'Save expense';

  @override
  String get expensesTitle => 'Expenses and payments';

  @override
  String get expensesDeleteHint =>
      'Tap an expense to edit it. Press and hold a row to delete it.';

  @override
  String get noExpenses =>
      'No expenses yet. Tap \"Add expense\" to add the first one.';

  @override
  String expensePaidBy(String name, String date) {
    return '$name paid · $date';
  }

  @override
  String get unknownMember => 'Unknown';

  @override
  String balanceGetsBack(String amount) {
    return 'gets back $amount';
  }

  @override
  String balanceOwes(String amount) {
    return 'owes $amount';
  }

  @override
  String get balanceSettled => 'settled up';

  @override
  String get deleteExpenseTitle => 'Delete this expense?';

  @override
  String deleteExpenseMessage(String title) {
    return '\"$title\" will be deleted for everyone in the group.';
  }

  @override
  String get deleteButton => 'Delete';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get expenseDeleted => 'Expense deleted.';

  @override
  String get scanReceiptTitle => 'Scan receipt';

  @override
  String get receiptCameraHint =>
      'Photograph a receipt or choose a photo to try reading its text.';

  @override
  String get receiptPhotoTips =>
      'For a good photo:\n• Put the receipt flat on a table, alone.\n• Take it from above and close, so the receipt fills the photo.\n• Avoid shadows and shine.';

  @override
  String get receiptTakePhoto => 'Take photo';

  @override
  String get receiptChooseFromGallery => 'Choose from gallery';

  @override
  String get receiptChooseAnother => 'Choose another photo';

  @override
  String get receiptGalleryPermissionError =>
      'Photo access is denied. Allow it in your device settings and try again.';

  @override
  String get receiptGalleryUnavailable =>
      'The photo library could not be opened. Please try again.';

  @override
  String get receiptCameraPermissionError =>
      'Camera access is denied. Allow it in your device settings and try again.';

  @override
  String get receiptCameraUnavailable =>
      'The camera could not be opened. Check that your device has a working camera and try again.';

  @override
  String get receiptPreviewTitle => 'Receipt photo';

  @override
  String get receiptImageError =>
      'The photo could not be displayed. Please choose another photo or retake it.';

  @override
  String get receiptRetake => 'Retake photo';

  @override
  String get receiptReadText => 'Read text';

  @override
  String get receiptOcrError =>
      'The receipt text could not be read. Please try again.';

  @override
  String get receiptRecognizedText => 'Recognized text';

  @override
  String get receiptNoText =>
      'No text was found. Try again with a clearer photo.';

  @override
  String get settleUpTitle => 'Settle up';

  @override
  String get settleUpHint => 'The fewest payments that settle everybody.';

  @override
  String get allSettledUp => 'Everybody is settled up.';

  @override
  String get markAsPaid => 'Paid';

  @override
  String get recordPaymentTitle => 'Record a payment';

  @override
  String paymentTooHigh(String amount) {
    return 'The amount can be at most $amount.';
  }

  @override
  String get saveButton => 'Save';

  @override
  String get paymentSaved => 'Payment saved.';

  @override
  String paymentLabel(String date) {
    return 'Payment · $date';
  }

  @override
  String get deletePaymentTitle => 'Delete this payment?';

  @override
  String get deletePaymentMessage =>
      'The balances will go back to how they were before this payment.';

  @override
  String get paymentDeleted => 'Payment deleted.';

  @override
  String get editExpenseTitle => 'Edit expense';

  @override
  String get saveChangesButton => 'Save changes';

  @override
  String get expenseUpdated => 'Expense updated.';

  @override
  String get splitItems => 'Items';

  @override
  String get addItemButton => 'Add item';

  @override
  String get itemNameLabel => 'Item';

  @override
  String get removeItemTooltip => 'Remove item';

  @override
  String get itemWhoHadIt => 'Who had it?';

  @override
  String get itemsPerPerson => 'Per person';

  @override
  String get splitErrorNoItems => 'Add at least one item.';

  @override
  String get splitErrorItem =>
      'Every item needs a name, an amount and at least one person.';

  @override
  String get splitErrorItemsTotal => 'The items must add up to the total.';

  @override
  String get offlineShowingSavedData => 'You\'re offline — showing saved data';

  @override
  String get receiptReviewTitle => 'Check receipt';

  @override
  String get receiptStoreLabel => 'Store';

  @override
  String get receiptTotalLabel => 'Total (₺)';

  @override
  String receiptVat(String amount) {
    return 'VAT: $amount';
  }

  @override
  String get receiptItemsTitle => 'Items';

  @override
  String get receiptAddItem => 'Add item';

  @override
  String get receiptItemNameRequired => 'Enter a name.';

  @override
  String get receiptItemAmountInvalid => 'Enter a valid amount.';

  @override
  String receiptItemsTotal(String itemsTotal, String total) {
    return 'Items: $itemsTotal · Receipt total: $total';
  }

  @override
  String get receiptTotalsMatch => 'The items match the receipt total.';

  @override
  String get receiptTotalsMismatch =>
      'The items do not add up to the receipt total. Fix the items or the total.';

  @override
  String get receiptTotalNotRead =>
      'The total could not be read. For a better result, put the receipt on a flat surface and take the photo again closer and without shadows, or enter the details yourself.';

  @override
  String get receiptStoreNotRead =>
      'The store name could not be read clearly. You can type it.';

  @override
  String get receiptDateNotRead =>
      'The date could not be read, so today is chosen.';

  @override
  String get receiptItemNameNotRead => 'Name could not be read';

  @override
  String get receiptCheckWarning =>
      'Some details could not be read. Check the fields with a red note.';

  @override
  String get receiptDiscountLabel => 'Discount (₺)';

  @override
  String receiptItemsAfterDiscount(
    String itemsTotal,
    String discount,
    String paid,
    String total,
  ) {
    return 'Items: $itemsTotal − discount: $discount = $paid · Receipt total: $total';
  }

  @override
  String get receiptDiscountNote =>
      'For the item split, the discount is shared out over the items by their prices.';

  @override
  String get receiptCopyTestReport => 'Copy test report';

  @override
  String get receiptTestReportQuestion =>
      'Did you compare every field with the receipt? The report saves the values on this screen as the right answers.';

  @override
  String get receiptTestReportUnknown =>
      'Empty fields and fields with a red note are saved as unknown, not as right answers.';

  @override
  String get receiptTestReportConfirm => 'Checked, copy';

  @override
  String get receiptTestReportCopied => 'Test report copied.';

  @override
  String get receiptItemNameCheck => 'May be misread, check it';

  @override
  String get receiptDateOld =>
      'This date is more than 30 days ago. Check the year.';

  @override
  String receiptItemQuantity(int count, String unitPrice) {
    return '$count × $unitPrice';
  }

  @override
  String receiptItemNameWithQuantity(String name, int count) {
    return '$name ($count pcs)';
  }

  @override
  String get receiptNoItems =>
      'No items were found. You can add them, or continue and split the total equally.';

  @override
  String get receiptContinueButton => 'Continue to split';

  @override
  String get viewReceiptButton => 'View receipt';

  @override
  String get receiptPhotoTitle => 'Receipt';

  @override
  String get receiptPhotoMissing => 'The receipt photo is not on this phone.';

  @override
  String get receiptAttached => 'Has a receipt photo';

  @override
  String get shoppingListTitle => 'Shopping list';

  @override
  String get addShoppingItemButton => 'Add item';

  @override
  String get shoppingItemNameLabel => 'What do we need?';

  @override
  String get shoppingItemNameEmpty => 'Please enter what to buy.';

  @override
  String get shoppingListEmpty =>
      'The list is empty. Add what the house needs.';

  @override
  String get shoppingListHint => 'Tap to tick off, press and hold to delete.';

  @override
  String get shoppingToBuyTitle => 'To buy';

  @override
  String get shoppingBoughtTitle => 'Bought';

  @override
  String get shoppingAllBought => 'Everything is bought.';

  @override
  String shoppingAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String shoppingBoughtBy(String name) {
    return 'Bought by $name';
  }

  @override
  String get deleteShoppingItemTitle => 'Delete item?';

  @override
  String deleteShoppingItemMessage(String name) {
    return '\"$name\" will be removed from the list for everyone in the group.';
  }

  @override
  String get shoppingItemDeleted => 'Item deleted';

  @override
  String get shoppingAddAsExpense => 'Add as expense';

  @override
  String get shoppingInExpenses => 'in expenses';

  @override
  String get shoppingExpenseSaved =>
      'The bought items were added as an expense.';

  @override
  String get choresTitle => 'Chores';

  @override
  String get addChoreTitle => 'Add chore';

  @override
  String get choresEmpty =>
      'No chores yet. Add one, e.g. \"Take out the trash\", and take turns.';

  @override
  String get choresHint => 'Press and hold a chore to delete it.';

  @override
  String get choreEveryDay => 'Every day';

  @override
  String get choreEveryWeek => 'Every week';

  @override
  String get choreEveryTwoWeeks => 'Every 2 weeks';

  @override
  String choreEveryNDays(int days) {
    return 'Every $days days';
  }

  @override
  String choreNowTurn(String name) {
    return 'Now: $name';
  }

  @override
  String choreNextTurn(String name, String date) {
    return 'Next: $name, from $date';
  }

  @override
  String get choreYou => 'You';

  @override
  String get choreDoneButton => 'Done';

  @override
  String get choreUndoButton => 'Undo';

  @override
  String get choreMarkedDone => 'Nice! Marked as done.';

  @override
  String get choreNameLabel => 'Chore';

  @override
  String get choreErrorName => 'Please enter a name for the chore.';

  @override
  String get choreFrequencyLabel => 'Repeats';

  @override
  String get choreWhoTitle => 'Who takes turns?';

  @override
  String get choreWhoHint =>
      'The turns go in the order you tick the people. It starts today with number 1.';

  @override
  String get choreErrorNoMembers => 'Tick at least one person.';

  @override
  String get deleteChoreTitle => 'Delete chore?';

  @override
  String deleteChoreMessage(String name) {
    return '\"$name\" will be deleted for everyone in the group.';
  }

  @override
  String get choreReminderChannel => 'Chore reminders';

  @override
  String get choreReminderTitle => 'It\'s your turn today';

  @override
  String choreReminderBody(String name) {
    return '$name';
  }

  @override
  String get inviteQrTitle => 'Invite with QR code';

  @override
  String get inviteQrHint =>
      'Your friend opens \"Join a group\" and scans this code.';

  @override
  String get closeButton => 'Close';

  @override
  String get scanInviteButton => 'Scan QR code';

  @override
  String get scanInviteTitle => 'Scan the group\'s QR code';

  @override
  String get scanInviteHint =>
      'Point the camera at the QR code on your friend\'s phone.';

  @override
  String get scanInviteWrongCode => 'This is not a CoTab invite.';

  @override
  String get scanInviteCameraError =>
      'The camera could not be opened. Allow camera access, or type the code instead.';
}
