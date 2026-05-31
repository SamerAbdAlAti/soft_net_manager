import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/account.dart';
import '../entities/category.dart';
import '../entities/company.dart';
import '../entities/currency.dart';
import '../repositories/lookups_repository.dart';

class GetCompanies {
  final LookupsRepository repository;
  GetCompanies(this.repository);
  Future<Either<Failure, List<Company>>> call({bool activeOnly = true}) =>
      repository.getCompanies(activeOnly: activeOnly);
}

class AddCompany {
  final LookupsRepository repository;
  AddCompany(this.repository);
  Future<Either<Failure, Company>> call(String name) => repository.addCompany(name);
}

class UpdateCompany {
  final LookupsRepository repository;
  UpdateCompany(this.repository);
  Future<Either<Failure, Company>> call(Company company) => repository.updateCompany(company);
}

class DeleteCompany {
  final LookupsRepository repository;
  DeleteCompany(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteCompany(id);
}

class GetAccounts {
  final LookupsRepository repository;
  GetAccounts(this.repository);
  Future<Either<Failure, List<Account>>> call({bool activeOnly = true}) =>
      repository.getAccounts(activeOnly: activeOnly);
}

class AddAccount {
  final LookupsRepository repository;
  AddAccount(this.repository);
  Future<Either<Failure, Account>> call(String name) => repository.addAccount(name);
}

class UpdateAccount {
  final LookupsRepository repository;
  UpdateAccount(this.repository);
  Future<Either<Failure, Account>> call(Account account) => repository.updateAccount(account);
}

class DeleteAccount {
  final LookupsRepository repository;
  DeleteAccount(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteAccount(id);
}

class GetCurrencies {
  final LookupsRepository repository;
  GetCurrencies(this.repository);
  Future<Either<Failure, List<Currency>>> call({bool activeOnly = true}) =>
      repository.getCurrencies(activeOnly: activeOnly);
}

class AddCurrency {
  final LookupsRepository repository;
  AddCurrency(this.repository);
  Future<Either<Failure, Currency>> call(String name, String symbol) =>
      repository.addCurrency(name, symbol);
}

class UpdateCurrency {
  final LookupsRepository repository;
  UpdateCurrency(this.repository);
  Future<Either<Failure, Currency>> call(Currency currency) => repository.updateCurrency(currency);
}

class DeleteCurrency {
  final LookupsRepository repository;
  DeleteCurrency(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteCurrency(id);
}

class GetCategories {
  final LookupsRepository repository;
  GetCategories(this.repository);
  Future<Either<Failure, List<Category>>> call({bool activeOnly = true}) =>
      repository.getCategories(activeOnly: activeOnly);
}

class AddCategory {
  final LookupsRepository repository;
  AddCategory(this.repository);
  Future<Either<Failure, Category>> call(String name) => repository.addCategory(name);
}

class UpdateCategory {
  final LookupsRepository repository;
  UpdateCategory(this.repository);
  Future<Either<Failure, Category>> call(Category category) => repository.updateCategory(category);
}

class DeleteCategory {
  final LookupsRepository repository;
  DeleteCategory(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteCategory(id);
}

class SeedInitialData {
  final LookupsRepository repository;
  SeedInitialData(this.repository);
  Future<void> call() async {
    final done = await repository.isSeedingDone();
    if (!done) await repository.seedInitialData();
  }
}
