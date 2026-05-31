import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/company.dart';
import '../../domain/entities/currency.dart';
import '../../domain/usecases/lookups_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class LookupsState extends Equatable {
  const LookupsState();
  @override
  List<Object?> get props => [];
}

class LookupsInitial extends LookupsState {
  const LookupsInitial();
}

class LookupsLoading extends LookupsState {
  const LookupsLoading();
}

class LookupsLoaded extends LookupsState {
  final List<Company> companies;
  final List<Account> accounts;
  final List<Currency> currencies;
  final List<Category> categories;

  const LookupsLoaded({
    required this.companies,
    required this.accounts,
    required this.currencies,
    required this.categories,
  });

  @override
  List<Object?> get props => [companies, accounts, currencies, categories];

  List<Company> get activeCompanies => companies.where((c) => c.isActive).toList();
  List<Account> get activeAccounts => accounts.where((a) => a.isActive).toList();
  List<Currency> get activeCurrencies => currencies.where((c) => c.isActive).toList();
  List<Category> get activeCategories => categories.where((c) => c.isActive).toList();
}

class LookupsError extends LookupsState {
  final String message;
  const LookupsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class LookupsCubit extends Cubit<LookupsState> {
  final GetCompanies getCompanies;
  final AddCompany addCompany;
  final UpdateCompany updateCompany;
  final DeleteCompany deleteCompany;
  final GetAccounts getAccounts;
  final AddAccount addAccount;
  final UpdateAccount updateAccount;
  final DeleteAccount deleteAccount;
  final GetCurrencies getCurrencies;
  final AddCurrency addCurrency;
  final UpdateCurrency updateCurrency;
  final DeleteCurrency deleteCurrency;
  final GetCategories getCategories;
  final AddCategory addCategory;
  final UpdateCategory updateCategory;
  final DeleteCategory deleteCategory;
  final SeedInitialData seedInitialData;

  LookupsCubit({
    required this.getCompanies,
    required this.addCompany,
    required this.updateCompany,
    required this.deleteCompany,
    required this.getAccounts,
    required this.addAccount,
    required this.updateAccount,
    required this.deleteAccount,
    required this.getCurrencies,
    required this.addCurrency,
    required this.updateCurrency,
    required this.deleteCurrency,
    required this.getCategories,
    required this.addCategory,
    required this.updateCategory,
    required this.deleteCategory,
    required this.seedInitialData,
  }) : super(const LookupsInitial());

  Future<void> loadAll() async {
    emit(const LookupsLoading());
    await seedInitialData();
    final companiesResult = await getCompanies(activeOnly: false);
    final accountsResult = await getAccounts(activeOnly: false);
    final currenciesResult = await getCurrencies(activeOnly: false);
    final categoriesResult = await getCategories(activeOnly: false);

    companiesResult.fold(
      (f) => emit(LookupsError(f.message)),
      (companies) => accountsResult.fold(
        (f) => emit(LookupsError(f.message)),
        (accounts) => currenciesResult.fold(
          (f) => emit(LookupsError(f.message)),
          (currencies) => categoriesResult.fold(
            (f) => emit(LookupsError(f.message)),
            (categories) => emit(LookupsLoaded(
              companies: companies,
              accounts: accounts,
              currencies: currencies,
              categories: categories,
            )),
          ),
        ),
      ),
    );
  }

  // Companies
  Future<void> addCompanyItem(String name) async =>
      (await addCompany(name)).fold((f) => null, (_) => loadAll());

  Future<void> updateCompanyItem(Company company) async =>
      (await updateCompany(company)).fold((f) => null, (_) => loadAll());

  Future<void> deleteCompanyItem(int id) async =>
      (await deleteCompany(id)).fold((f) => null, (_) => loadAll());

  // Accounts
  Future<void> addAccountItem(String name) async =>
      (await addAccount(name)).fold((f) => null, (_) => loadAll());

  Future<void> updateAccountItem(Account account) async =>
      (await updateAccount(account)).fold((f) => null, (_) => loadAll());

  Future<void> deleteAccountItem(int id) async =>
      (await deleteAccount(id)).fold((f) => null, (_) => loadAll());

  // Currencies
  Future<void> addCurrencyItem(String name, String symbol) async =>
      (await addCurrency(name, symbol)).fold((f) => null, (_) => loadAll());

  Future<void> updateCurrencyItem(Currency currency) async =>
      (await updateCurrency(currency)).fold((f) => null, (_) => loadAll());

  Future<void> deleteCurrencyItem(int id) async =>
      (await deleteCurrency(id)).fold((f) => null, (_) => loadAll());

  // Categories
  Future<void> addCategoryItem(String name) async =>
      (await addCategory(name)).fold((f) => null, (_) => loadAll());

  Future<void> updateCategoryItem(Category category) async =>
      (await updateCategory(category)).fold((f) => null, (_) => loadAll());

  Future<void> deleteCategoryItem(int id) async =>
      (await deleteCategory(id)).fold((f) => null, (_) => loadAll());
}
