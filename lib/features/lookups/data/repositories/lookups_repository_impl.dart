import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/company.dart';
import '../../domain/entities/currency.dart';
import '../../domain/repositories/lookups_repository.dart';
import '../datasources/lookups_local_datasource.dart';
import '../models/account_ob.dart';
import '../models/category_ob.dart';
import '../models/company_ob.dart';
import '../models/currency_ob.dart';

class LookupsRepositoryImpl implements LookupsRepository {
  final LookupsLocalDatasource datasource;
  LookupsRepositoryImpl(this.datasource);

  // ─── Companies ────────────────────────────────────────────────────────────
  @override
  Future<Either<Failure, List<Company>>> getCompanies({bool activeOnly = true}) async {
    try {
      final obs = datasource.getCompanies(activeOnly: activeOnly);
      return Right(obs.map(_mapCompany).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Company>> addCompany(String name) async {
    try {
      final ob = CompanyOb(name: name);
      final id = datasource.putCompany(ob);
      ob.id = id;
      return Right(_mapCompany(ob));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Company>> updateCompany(Company company) async {
    try {
      final ob = datasource.getCompany(company.id) ?? CompanyOb(name: company.name);
      ob.name = company.name;
      ob.isActive = company.isActive;
      datasource.putCompany(ob);
      return Right(company);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCompany(int id) async {
    try {
      final ob = datasource.getCompany(id);
      if (ob != null) {
        ob.isActive = false;
        datasource.putCompany(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ─── Accounts ─────────────────────────────────────────────────────────────
  @override
  Future<Either<Failure, List<Account>>> getAccounts({bool activeOnly = true}) async {
    try {
      final obs = datasource.getAccounts(activeOnly: activeOnly);
      return Right(obs.map(_mapAccount).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Account>> addAccount(String name) async {
    try {
      final ob = AccountOb(name: name);
      final id = datasource.putAccount(ob);
      ob.id = id;
      return Right(_mapAccount(ob));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Account>> updateAccount(Account account) async {
    try {
      final ob = datasource.getAccount(account.id) ?? AccountOb(name: account.name);
      ob.name = account.name;
      ob.isActive = account.isActive;
      datasource.putAccount(ob);
      return Right(account);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount(int id) async {
    try {
      final ob = datasource.getAccount(id);
      if (ob != null) {
        ob.isActive = false;
        datasource.putAccount(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ─── Currencies ───────────────────────────────────────────────────────────
  @override
  Future<Either<Failure, List<Currency>>> getCurrencies({bool activeOnly = true}) async {
    try {
      final obs = datasource.getCurrencies(activeOnly: activeOnly);
      return Right(obs.map(_mapCurrency).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Currency>> addCurrency(String name, String symbol) async {
    try {
      final ob = CurrencyOb(name: name, symbol: symbol);
      final id = datasource.putCurrency(ob);
      ob.id = id;
      return Right(_mapCurrency(ob));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Currency>> updateCurrency(Currency currency) async {
    try {
      final ob = datasource.getCurrency(currency.id) ??
          CurrencyOb(name: currency.name, symbol: currency.symbol);
      ob.name = currency.name;
      ob.symbol = currency.symbol;
      ob.isActive = currency.isActive;
      datasource.putCurrency(ob);
      return Right(currency);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCurrency(int id) async {
    try {
      final ob = datasource.getCurrency(id);
      if (ob != null) {
        ob.isActive = false;
        datasource.putCurrency(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ─── Categories ───────────────────────────────────────────────────────────
  @override
  Future<Either<Failure, List<Category>>> getCategories({bool activeOnly = true}) async {
    try {
      final obs = datasource.getCategories(activeOnly: activeOnly);
      return Right(obs.map(_mapCategory).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Category>> addCategory(String name) async {
    try {
      final ob = CategoryOb(name: name);
      final id = datasource.putCategory(ob);
      ob.id = id;
      return Right(_mapCategory(ob));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Category>> updateCategory(Category category) async {
    try {
      final ob = datasource.getCategory(category.id) ?? CategoryOb(name: category.name);
      ob.name = category.name;
      ob.isActive = category.isActive;
      datasource.putCategory(ob);
      return Right(category);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCategory(int id) async {
    try {
      final ob = datasource.getCategory(id);
      if (ob != null) {
        ob.isActive = false;
        datasource.putCategory(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ─── Seeding ──────────────────────────────────────────────────────────────
  @override
  Future<bool> isSeedingDone() async => datasource.isSeedingDone();

  @override
  Future<void> seedInitialData() => datasource.seedInitialData();

  // ─── Mappers ──────────────────────────────────────────────────────────────
  Company _mapCompany(CompanyOb ob) =>
      Company(id: ob.id, name: ob.name, isActive: ob.isActive);

  Account _mapAccount(AccountOb ob) =>
      Account(id: ob.id, name: ob.name, isActive: ob.isActive);

  Currency _mapCurrency(CurrencyOb ob) =>
      Currency(id: ob.id, name: ob.name, symbol: ob.symbol, isActive: ob.isActive);

  Category _mapCategory(CategoryOb ob) =>
      Category(id: ob.id, name: ob.name, isActive: ob.isActive);
}
