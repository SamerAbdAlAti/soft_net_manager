import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transaction_entity.dart';

abstract class TransactionsRepository {
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? type,
    int? categoryId,
    String? searchText,
  });

  Future<Either<Failure, TransactionEntity>> addTransaction(TransactionEntity tx);
  Future<Either<Failure, TransactionEntity>> updateTransaction(TransactionEntity tx);
  Future<Either<Failure, void>> deleteTransaction(int id);

  Future<Either<Failure, double>> getTotalIncome({DateTime? from, DateTime? to, int? accountId, int? companyId});
  Future<Either<Failure, double>> getTotalExpenses({DateTime? from, DateTime? to, int? accountId, int? companyId});
}
