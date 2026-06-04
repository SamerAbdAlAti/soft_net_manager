import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/state/data_changed_notifier.dart';
import '../../domain/entities/ziad_card_entity.dart';
import '../../domain/usecases/ziad_card_usecases.dart';

// ─── States ───────────────────────────────────────────────────────────────────

abstract class ZiadCardsState extends Equatable {
  const ZiadCardsState();
  @override
  List<Object?> get props => [];
}

class ZiadCardsInitial extends ZiadCardsState {
  const ZiadCardsInitial();
}

class ZiadCardsLoading extends ZiadCardsState {
  const ZiadCardsLoading();
}

class ZiadCardsLoaded extends ZiadCardsState {
  final List<ZiadCardEntity> items;
  const ZiadCardsLoaded(this.items);
  @override
  List<Object?> get props => [items];
}

class ZiadCardsError extends ZiadCardsState {
  final String message;
  const ZiadCardsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── Cubit ────────────────────────────────────────────────────────────────────

class ZiadCardsCubit extends Cubit<ZiadCardsState> {
  final GetZiadCards getZiadCards;
  final AddZiadCard addZiadCard;
  final UpdateZiadCard updateZiadCard;
  final DeleteZiadCard deleteZiadCard;
  final DataChangedNotifier notifier;

  DateTime? _from;
  DateTime? _to;
  int? _companyId;
  int? _accountId;
  String? _searchText;

  ZiadCardsCubit({
    required this.getZiadCards,
    required this.addZiadCard,
    required this.updateZiadCard,
    required this.deleteZiadCard,
    required this.notifier,
  }) : super(const ZiadCardsInitial());

  Future<void> load({
    DateTime? from,
    DateTime? to,
    int? companyId,
    int? accountId,
    String? searchText,
  }) async {
    _from = from;
    _to = to;
    _companyId = companyId;
    _accountId = accountId;
    _searchText = searchText;

    emit(const ZiadCardsLoading());
    final result = await getZiadCards(
      from: from, to: to, companyId: companyId,
      accountId: accountId, searchText: searchText,
    );
    result.fold(
      (f) => emit(ZiadCardsError(f.message)),
      (items) => emit(ZiadCardsLoaded(items)),
    );
  }

  Future<void> reload() => load(
        from: _from, to: _to, companyId: _companyId,
        accountId: _accountId, searchText: _searchText,
      );

  Future<void> add(ZiadCardEntity card) async =>
      (await addZiadCard(card)).fold(
        (f) => emit(ZiadCardsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> update(ZiadCardEntity card) async =>
      (await updateZiadCard(card)).fold(
        (f) => emit(ZiadCardsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );

  Future<void> delete(int id) async =>
      (await deleteZiadCard(id)).fold(
        (f) => emit(ZiadCardsError(f.message)),
        (_) => reload().then((_) => notifier.notify()),
      );
}
