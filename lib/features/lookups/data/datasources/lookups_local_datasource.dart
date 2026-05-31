import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../objectbox.g.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../models/account_ob.dart';
import '../models/category_ob.dart';
import '../models/company_ob.dart';
import '../models/currency_ob.dart';

class LookupsLocalDatasource {
  final ObjectBoxStore _store;
  final SharedPreferences _prefs;

  late final Box<CompanyOb> _companyBox;
  late final Box<AccountOb> _accountBox;
  late final Box<CurrencyOb> _currencyBox;
  late final Box<CategoryOb> _categoryBox;

  LookupsLocalDatasource(this._store, this._prefs) {
    _companyBox = _store.box<CompanyOb>();
    _accountBox = _store.box<AccountOb>();
    _currencyBox = _store.box<CurrencyOb>();
    _categoryBox = _store.box<CategoryOb>();
  }

  // Companies
  List<CompanyOb> getCompanies({bool activeOnly = true}) {
    if (activeOnly) {
      return _companyBox.query(CompanyOb_.isActive.equals(true)).build().find();
    }
    return _companyBox.getAll();
  }

  int putCompany(CompanyOb company) => _companyBox.put(company);
  CompanyOb? getCompany(int id) => _companyBox.get(id);

  // Accounts
  List<AccountOb> getAccounts({bool activeOnly = true}) {
    if (activeOnly) {
      return _accountBox.query(AccountOb_.isActive.equals(true)).build().find();
    }
    return _accountBox.getAll();
  }

  int putAccount(AccountOb account) => _accountBox.put(account);
  AccountOb? getAccount(int id) => _accountBox.get(id);

  // Currencies
  List<CurrencyOb> getCurrencies({bool activeOnly = true}) {
    if (activeOnly) {
      return _currencyBox.query(CurrencyOb_.isActive.equals(true)).build().find();
    }
    return _currencyBox.getAll();
  }

  int putCurrency(CurrencyOb currency) => _currencyBox.put(currency);
  CurrencyOb? getCurrency(int id) => _currencyBox.get(id);

  // Categories
  List<CategoryOb> getCategories({bool activeOnly = true}) {
    if (activeOnly) {
      return _categoryBox.query(CategoryOb_.isActive.equals(true)).build().find();
    }
    return _categoryBox.getAll();
  }

  int putCategory(CategoryOb category) => _categoryBox.put(category);
  CategoryOb? getCategory(int id) => _categoryBox.get(id);

  // Seeding
  bool isSeedingDone() => _prefs.getBool(AppConstants.seedingDoneKey) ?? false;

  Future<void> seedInitialData() async {
    // Companies
    for (final name in AppConstants.seedCompanies) {
      _companyBox.put(CompanyOb(name: name));
    }
    // Accounts
    for (final name in AppConstants.seedAccounts) {
      _accountBox.put(AccountOb(name: name));
    }
    // Currencies
    for (final c in AppConstants.seedCurrencies) {
      _currencyBox.put(CurrencyOb(name: c['name']!, symbol: c['symbol']!));
    }
    // Categories
    for (final name in AppConstants.seedCategories) {
      _categoryBox.put(CategoryOb(name: name));
    }
    await _prefs.setBool(AppConstants.seedingDoneKey, true);
  }
}
