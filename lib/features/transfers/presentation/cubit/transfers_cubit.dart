import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/state/data_changed_notifier.dart';
import '../../domain/entities/transfer_entity.dart';
import '../../domain/usecases/transfer_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class TransfersState extends Equatable {
  const TransfersState();
  @override
  List<Object?> get props => [];
}

class TransfersInitial extends TransfersState {
  const TransfersInitial();
}

class TransfersLoading extends TransfersState {
  const TransfersLoading();
}

class TransfersLoaded extends TransfersState {
  final List<TransferEntity> items;
  const TransfersLoaded(this.items);
  @override
  List<Object?> get props => [items];
}

class TransfersError extends TransfersState {
  final String message;
  const TransfersError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class TransfersCubit extends Cubit<TransfersState> {
  final GetTransfers getTransfers;
  final AddTransfer addTransfer;
  final UpdateTransfer updateTransfer;
  final DeleteTransfer deleteTransfer;
  final UpdateTransferStatus updateTransferStatus;
  final DataChangedNotifier notifier;

  DateTime? _from;
  DateTime? _to;
  int? _companyId;
  int? _accountId;
  String? _status;
  String? _searchText;

  TransfersCubit({
    required this.getTransfers,
    required this.addTransfer,
    required this.updateTransfer,
    required this.deleteTransfer,
    required this.updateTransferStatus,
    required this.notifier,
  }) : super(const TransfersInitial());

  Future<void> load({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? status,
    String? searchText,
  }) async {
    _from = from;
    _to = to;
    _companyId = companyId;
    _accountId = accountId;
    _status = status;
    _searchText = searchText;

    emit(const TransfersLoading());
    final result = await getTransfers(
      from: from, to: to, companyId: companyId,
      accountId: accountId, status: status, searchText: searchText,
    );
    result.fold(
      (f) => emit(TransfersError(f.message)),
      (items) => emit(TransfersLoaded(items)),
    );
  }

  Future<void> reload() => load(
        from: _from, to: _to, companyId: _companyId,
        accountId: _accountId, status: _status, searchText: _searchText,
      );

  Future<void> add(TransferEntity transfer) async =>
      (await addTransfer(transfer)).fold(
        (f) => emit(TransfersError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> update(TransferEntity transfer) async =>
      (await updateTransfer(transfer)).fold(
        (f) => emit(TransfersError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> delete(int id) async =>
      (await deleteTransfer(id)).fold(
        (f) => emit(TransfersError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> changeStatus(int id, String status) async =>
      (await updateTransferStatus(id, status)).fold(
        (f) => emit(TransfersError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );
}
