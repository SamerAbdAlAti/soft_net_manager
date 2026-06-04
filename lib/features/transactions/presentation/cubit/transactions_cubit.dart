import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/state/data_changed_notifier.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/usecases/transaction_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class TransactionsState extends Equatable {
  const TransactionsState();
  @override
  List<Object?> get props => [];
}

class TransactionsInitial extends TransactionsState {
  const TransactionsInitial();
}

class TransactionsLoading extends TransactionsState {
  const TransactionsLoading();
}

class TransactionsLoaded extends TransactionsState {
  final List<TransactionEntity> items;
  const TransactionsLoaded(this.items);
  @override
  List<Object?> get props => [items];
}

class TransactionsError extends TransactionsState {
  final String message;
  const TransactionsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class TransactionsCubit extends Cubit<TransactionsState> {
  final GetTransactions getTransactions;
  final AddTransaction addTransaction;
  final UpdateTransaction updateTransaction;
  final DeleteTransaction deleteTransaction;
  final DataChangedNotifier notifier;

  DateTime? _from;
  DateTime? _to;
  int? _companyId;
  int? _accountId;
  String? _type;
  int? _categoryId;
  String? _searchText;

  TransactionsCubit({
    required this.getTransactions,
    required this.addTransaction,
    required this.updateTransaction,
    required this.deleteTransaction,
    required this.notifier,
  }) : super(const TransactionsInitial());

  Future<void> load({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? type,
    int? categoryId,
    String? searchText,
  }) async {
    _from = from;
    _to = to;
    _companyId = companyId;
    _accountId = accountId;
    _type = type;
    _categoryId = categoryId;
    _searchText = searchText;

    emit(const TransactionsLoading());
    final result = await getTransactions(
      from: from, to: to, companyId: companyId, accountId: accountId,
      type: type, categoryId: categoryId, searchText: searchText,
    );
    result.fold(
      (f) => emit(TransactionsError(f.message)),
      (items) => emit(TransactionsLoaded(items)),
    );
  }

  Future<void> reload() => load(
        from: _from, to: _to, companyId: _companyId,
        accountId: _accountId, type: _type,
        categoryId: _categoryId, searchText: _searchText,
      );

  Future<void> add(TransactionEntity tx) async =>
      (await addTransaction(tx)).fold(
        (f) => emit(TransactionsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> update(TransactionEntity tx) async =>
      (await updateTransaction(tx)).fold(
        (f) => emit(TransactionsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> delete(int id) async =>
      (await deleteTransaction(id)).fold(
        (f) => emit(TransactionsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );
}
