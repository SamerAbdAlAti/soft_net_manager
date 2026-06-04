class AppConstants {
  AppConstants._();

  static const String appName = 'شبكة سوفت - إدارة مالية';
  static const String appTitle = 'شبكة سوفت';

  // Seeding key
  static const String seedingDoneKey = 'seeding_done_v1';
  static const String lastBackupKey = 'last_backup_date';

  // Global calculation settings
  static const String loansAsIncomeKey      = 'calc_loans_as_income';
  static const String allTransfersIncomeKey = 'calc_all_transfers_income';
  static const String excludeZiadKey        = 'calc_exclude_ziad';
  // Transaction types
  static const String typeIncome = 'دخل';
  static const String typeExpense = 'مصروف';

  // Transfer statuses
  static const String statusPending = 'لم يتم التحويل';
  static const String statusConfirmed = 'تم التحويل';

  // Default values
  static const int pageSize = 20;

  // Seed data
  static const List<String> seedCompanies = [
    'شبكة سوفت الشمال',
    'شبكة سوفت الجنوب',
  ];

  static const List<String> seedAccounts = [
    'نقد يد',
    'جوال باي تاجر',
    'توفير بنك فلسطين',
    'بال باي',
  ];

  static const List<Map<String, String>> seedCurrencies = [
    {'name': 'شيكل', 'symbol': '₪'},
    {'name': 'دولار', 'symbol': '\$'},
    {'name': 'دينار', 'symbol': 'JD'},
  ];

  static const List<String> seedCategories = [
    'رواتب وأجور',
    'معدات وأدوات',
    'صيانة وتصليح',
    'اتصالات ورصيد',
    'بطاقات',
    'إيجار',
    'مصاريف متفرقة',
    'إيرادات',
  ];
}
