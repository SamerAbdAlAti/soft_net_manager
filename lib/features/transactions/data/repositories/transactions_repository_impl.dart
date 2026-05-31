import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transactions_repository.dart';
import '../datasources/transactions_local_datasource.dart';
import '../models/transaction_ob.dart';

class TransactionsRepositoryImpl implements TransactionsRepository {
  final TransactionsLocalDatasource datasource;
  TransactionsRepositoryImpl(this.datasource);

  @override
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    DateTime? from, DateTime? to, int? companyId, int? accountId,
    String? type, int? categoryId, String? searchText,
  }) async {
    try {
      final obs = datasource.getTransactions(
        from: from, to: to, companyId: companyId, accountId: accountId,
        type: type, categoryId: categoryId, searchText: searchText,
      );
      return Right(obs.map(_map).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TransactionEntity>> addTransaction(TransactionEntity tx) async {
    try {
      final ob = _toOb(tx);
      final id = datasource.putTransaction(ob);
      return Right(_map(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, TransactionEntity>> updateTransaction(TransactionEntity tx) async {
    try {
      final existing = datasource.getTransaction(tx.id) ?? _toOb(tx);
      existing
        ..date = tx.date
        ..companyId = tx.companyId
        ..accountId = tx.accountId
        ..type = tx.type
        ..amount = tx.amount
        ..currencyId = tx.currencyId
        ..description = tx.description
        ..categoryId = tx.categoryId
        ..note = tx.note;
      datasource.putTransaction(existing);
      return Right(tx);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTransaction(int id) async {
    try {
      final ob = datasource.getTransaction(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putTransaction(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalIncome({DateTime? from, DateTime? to, int? accountId, int? companyId}) async {
    try {
      return Right(datasource.getTotalByType('دخل', from: from, to: to, accountId: accountId, companyId: companyId));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalExpenses({DateTime? from, DateTime? to, int? accountId, int? companyId}) async {
    try {
      return Right(datasource.getTotalByType('مصروف', from: from, to: to, accountId: accountId, companyId: companyId));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  TransactionEntity _map(TransactionOb ob) => TransactionEntity(
        id: ob.id, date: ob.date, companyId: ob.companyId, accountId: ob.accountId,
        type: ob.type, amount: ob.amount, currencyId: ob.currencyId,
        description: ob.description, categoryId: ob.categoryId, note: ob.note, isDeleted: ob.isDeleted,
      );

  TransactionOb _toOb(TransactionEntity e) => TransactionOb(
        date: e.date, companyId: e.companyId, accountId: e.accountId,
        type: e.type, amount: e.amount, currencyId: e.currencyId,
        description: e.description, categoryId: e.categoryId, note: e.note,
      )..id = e.id;
}
