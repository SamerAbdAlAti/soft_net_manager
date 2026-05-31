import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar')];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'شبكة سوفت - إدارة مالية'**
  String get appTitle;

  /// No description provided for @dashboard.
  ///
  /// In ar, this message translates to:
  /// **'لوحة التحكم'**
  String get dashboard;

  /// No description provided for @transactions.
  ///
  /// In ar, this message translates to:
  /// **'المعاملات'**
  String get transactions;

  /// No description provided for @transfers.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات'**
  String get transfers;

  /// No description provided for @ziadCards.
  ///
  /// In ar, this message translates to:
  /// **'بطاقات زياد مرتجى'**
  String get ziadCards;

  /// No description provided for @linkedOutflows.
  ///
  /// In ar, this message translates to:
  /// **'الصادرات المرتبطة'**
  String get linkedOutflows;

  /// No description provided for @reports.
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @totalIncome.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الدخل'**
  String get totalIncome;

  /// No description provided for @totalExpenses.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المصروفات'**
  String get totalExpenses;

  /// No description provided for @netPeriod.
  ///
  /// In ar, this message translates to:
  /// **'صافي الفترة'**
  String get netPeriod;

  /// No description provided for @transactionCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد المعاملات'**
  String get transactionCount;

  /// No description provided for @actualBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد النقدي الفعلي الكلي'**
  String get actualBalance;

  /// No description provided for @accountBalances.
  ///
  /// In ar, this message translates to:
  /// **'أرصدة الحسابات'**
  String get accountBalances;

  /// No description provided for @companyBalances.
  ///
  /// In ar, this message translates to:
  /// **'أرصدة الشركات'**
  String get companyBalances;

  /// No description provided for @addTransaction.
  ///
  /// In ar, this message translates to:
  /// **'إضافة معاملة'**
  String get addTransaction;

  /// No description provided for @addTransfer.
  ///
  /// In ar, this message translates to:
  /// **'إضافة تحويل'**
  String get addTransfer;

  /// No description provided for @addZiadCard.
  ///
  /// In ar, this message translates to:
  /// **'إضافة بطاقة'**
  String get addZiadCard;

  /// No description provided for @date.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get date;

  /// No description provided for @company.
  ///
  /// In ar, this message translates to:
  /// **'الشركة'**
  String get company;

  /// No description provided for @account.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get account;

  /// No description provided for @type.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get type;

  /// No description provided for @amount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amount;

  /// No description provided for @currency.
  ///
  /// In ar, this message translates to:
  /// **'العملة'**
  String get currency;

  /// No description provided for @description.
  ///
  /// In ar, this message translates to:
  /// **'البيان'**
  String get description;

  /// No description provided for @category.
  ///
  /// In ar, this message translates to:
  /// **'الفئة'**
  String get category;

  /// No description provided for @income.
  ///
  /// In ar, this message translates to:
  /// **'دخل'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get expense;

  /// No description provided for @cumulativeBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد التراكمي'**
  String get cumulativeBalance;

  /// No description provided for @notes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get notes;

  /// No description provided for @actions.
  ///
  /// In ar, this message translates to:
  /// **'إجراءات'**
  String get actions;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @from.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get from;

  /// No description provided for @transferAmount.
  ///
  /// In ar, this message translates to:
  /// **'قيمة الحوالة'**
  String get transferAmount;

  /// No description provided for @purpose.
  ///
  /// In ar, this message translates to:
  /// **'وذلك عن'**
  String get purpose;

  /// No description provided for @status.
  ///
  /// In ar, this message translates to:
  /// **'الحالة'**
  String get status;

  /// No description provided for @image.
  ///
  /// In ar, this message translates to:
  /// **'الصورة'**
  String get image;

  /// No description provided for @pending.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم التحويل'**
  String get pending;

  /// No description provided for @confirmed.
  ///
  /// In ar, this message translates to:
  /// **'تم التحويل'**
  String get confirmed;

  /// No description provided for @invoiceImage.
  ///
  /// In ar, this message translates to:
  /// **'صورة الفاتورة'**
  String get invoiceImage;

  /// No description provided for @filterPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الفترة الزمنية'**
  String get filterPeriod;

  /// No description provided for @from_date.
  ///
  /// In ar, this message translates to:
  /// **'من تاريخ'**
  String get from_date;

  /// No description provided for @to_date.
  ///
  /// In ar, this message translates to:
  /// **'إلى تاريخ'**
  String get to_date;

  /// No description provided for @search.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get search;

  /// No description provided for @noData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات'**
  String get noData;

  /// No description provided for @backup.
  ///
  /// In ar, this message translates to:
  /// **'نسخ احتياطي'**
  String get backup;

  /// No description provided for @restore.
  ///
  /// In ar, this message translates to:
  /// **'استعادة'**
  String get restore;

  /// No description provided for @lastBackup.
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة احتياطية'**
  String get lastBackup;

  /// No description provided for @backupSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ بنجاح'**
  String get backupSuccess;

  /// No description provided for @restoreSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت الاستعادة بنجاح'**
  String get restoreSuccess;

  /// No description provided for @lookupLists.
  ///
  /// In ar, this message translates to:
  /// **'القوائم المرجعية'**
  String get lookupLists;

  /// No description provided for @companies.
  ///
  /// In ar, this message translates to:
  /// **'الشركات'**
  String get companies;

  /// No description provided for @accounts.
  ///
  /// In ar, this message translates to:
  /// **'الحسابات'**
  String get accounts;

  /// No description provided for @currencies.
  ///
  /// In ar, this message translates to:
  /// **'العملات'**
  String get currencies;

  /// No description provided for @categories.
  ///
  /// In ar, this message translates to:
  /// **'الفئات'**
  String get categories;

  /// No description provided for @add.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get add;

  /// No description provided for @name.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get name;

  /// No description provided for @symbol.
  ///
  /// In ar, this message translates to:
  /// **'الرمز'**
  String get symbol;

  /// No description provided for @active.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In ar, this message translates to:
  /// **'غير نشط'**
  String get inactive;

  /// No description provided for @confirmedTransfers.
  ///
  /// In ar, this message translates to:
  /// **'الصادرات - التحويلات المؤكدة'**
  String get confirmedTransfers;

  /// No description provided for @ziadCardsSummary.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي بطاقات زياد مرتجى'**
  String get ziadCardsSummary;

  /// No description provided for @totalOutflows.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي الكلي'**
  String get totalOutflows;

  /// No description provided for @exportPdf.
  ///
  /// In ar, this message translates to:
  /// **'تصدير PDF'**
  String get exportPdf;

  /// No description provided for @byCompany.
  ///
  /// In ar, this message translates to:
  /// **'حسب الشركة'**
  String get byCompany;

  /// No description provided for @byCategory.
  ///
  /// In ar, this message translates to:
  /// **'حسب الفئة'**
  String get byCategory;

  /// No description provided for @percentage.
  ///
  /// In ar, this message translates to:
  /// **'النسبة'**
  String get percentage;

  /// No description provided for @net.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get net;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحذف'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من حذف هذا السجل؟'**
  String get deleteConfirmMessage;

  /// No description provided for @required.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get required;

  /// No description provided for @invalidAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ غير صالح'**
  String get invalidAmount;

  /// No description provided for @selectImage.
  ///
  /// In ar, this message translates to:
  /// **'اختر صورة'**
  String get selectImage;

  /// No description provided for @viewImage.
  ///
  /// In ar, this message translates to:
  /// **'عرض الصورة'**
  String get viewImage;

  /// No description provided for @noImage.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد صورة'**
  String get noImage;

  /// No description provided for @dateTime.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ/الوقت'**
  String get dateTime;

  /// No description provided for @transferExpenses.
  ///
  /// In ar, this message translates to:
  /// **'مصروفات التحويلات'**
  String get transferExpenses;

  /// No description provided for @txExpenses.
  ///
  /// In ar, this message translates to:
  /// **'مصروفات المعاملات'**
  String get txExpenses;

  /// No description provided for @ziadExpenses.
  ///
  /// In ar, this message translates to:
  /// **'مصروفات زياد'**
  String get ziadExpenses;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
