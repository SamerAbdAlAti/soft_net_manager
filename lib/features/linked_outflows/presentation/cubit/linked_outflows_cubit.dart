import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../transfers/domain/entities/transfer_entity.dart';
import '../../../ziad_cards/domain/entities/ziad_card_entity.dart';
import '../../domain/usecases/linked_outflows_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class LinkedOutflowsState extends Equatable {
  const LinkedOutflowsState();
  @override
  List<Object?> get props => [];
}

class LinkedOutflowsInitial extends LinkedOutflowsState {
  const LinkedOutflowsInitial();
}

class LinkedOutflowsLoading extends LinkedOutflowsState {
  const LinkedOutflowsLoading();
}

class LinkedOutflowsLoaded extends LinkedOutflowsState {
  final List<TransferEntity> confirmedTransfers;
  final List<ZiadCardEntity> ziadCards;
  final double transferTotal;
  final double ziadTotal;
  final double grandTotal;

  const LinkedOutflowsLoaded({
    required this.confirmedTransfers,
    required this.ziadCards,
    required this.transferTotal,
    required this.ziadTotal,
    required this.grandTotal,
  });

  @override
  List<Object?> get props => [confirmedTransfers, ziadCards, transferTotal, ziadTotal, grandTotal];
}

class LinkedOutflowsError extends LinkedOutflowsState {
  final String message;
  const LinkedOutflowsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class LinkedOutflowsCubit extends Cubit<LinkedOutflowsState> {
  final GetLinkedOutflows getLinkedOutflows;

  LinkedOutflowsCubit({required this.getLinkedOutflows}) : super(const LinkedOutflowsInitial());

  Future<void> load({DateTime? from, DateTime? to}) async {
    emit(const LinkedOutflowsLoading());
    try {
      final data = await getLinkedOutflows(from: from, to: to);
      emit(LinkedOutflowsLoaded(
        confirmedTransfers: data['confirmedTransfers'] as List<TransferEntity>,
        ziadCards: data['ziadCards'] as List<ZiadCardEntity>,
        transferTotal: data['transferTotal'] as double,
        ziadTotal: data['ziadTotal'] as double,
        grandTotal: data['grandTotal'] as double,
      ));
    } catch (e) {
      emit(LinkedOutflowsError(e.toString()));
    }
  }
}
