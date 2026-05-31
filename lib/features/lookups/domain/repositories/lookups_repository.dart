import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/account.dart';
import '../entities/category.dart';
import '../entities/company.dart';
import '../entities/currency.dart';

abstract class LookupsRepository {
  // Companies
  Future<Either<Failure, List<Company>>> getCompanies({bool activeOnly = true});
  Future<Either<Failure, Company>> addCompany(String name);
  Future<Either<Failure, Company>> updateCompany(Company company);
  Future<Either<Failure, void>> deleteCompany(int id);

  // Accounts
  Future<Either<Failure, List<Account>>> getAccounts({bool activeOnly = true});
  Future<Either<Failure, Account>> addAccount(String name);
  Future<Either<Failure, Account>> updateAccount(Account account);
  Future<Either<Failure, void>> deleteAccount(int id);

  // Currencies
  Future<Either<Failure, List<Currency>>> getCurrencies({bool activeOnly = true});
  Future<Either<Failure, Currency>> addCurrency(String name, String symbol);
  Future<Either<Failure, Currency>> updateCurrency(Currency currency);
  Future<Either<Failure, void>> deleteCurrency(int id);

  // Categories
  Future<Either<Failure, List<Category>>> getCategories({bool activeOnly = true});
  Future<Either<Failure, Category>> addCategory(String name);
  Future<Either<Failure, Category>> updateCategory(Category category);
  Future<Either<Failure, void>> deleteCategory(int id);

  // Seeding
  Future<bool> isSeedingDone();
  Future<void> seedInitialData();
}
