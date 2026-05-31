import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/transaction_entity.dart';
import '../repositories/transactions_repository.dart';

class GetTransactions {
  final TransactionsRepository repository;
  GetTransactions(this.repository);

  Future<Either<Failure, List<TransactionEntity>>> call({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? type,
    int? categoryId,
    String? searchText,
  }) =>
      repository.getTransactions(
        from: from,
        to: to,
        companyId: companyId,
        accountId: accountId,
        type: type,
        categoryId: categoryId,
        searchText: searchText,
      );
}

class AddTransaction {
  final TransactionsRepository repository;
  AddTransaction(this.repository);
  Future<Either<Failure, TransactionEntity>> call(TransactionEntity tx) =>
      repository.addTransaction(tx);
}

class UpdateTransaction {
  final TransactionsRepository repository;
  UpdateTransaction(this.repository);
  Future<Either<Failure, TransactionEntity>> call(TransactionEntity tx) =>
      repository.updateTransaction(tx);
}

class DeleteTransaction {
  final TransactionsRepository repository;
  DeleteTransaction(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteTransaction(id);
}
