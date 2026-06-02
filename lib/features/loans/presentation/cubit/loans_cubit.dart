import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/loan_entry_entity.dart';
import '../../domain/entities/partner_entity.dart';
import '../../domain/usecases/loans_usecases.dart';

// ── States ────────────────────────────────────────────────────────────────────

abstract class LoansState extends Equatable {
  const LoansState();
  @override
  List<Object?> get props => [];
}

class LoansInitial extends LoansState {
  const LoansInitial();
}

class LoansLoading extends LoansState {
  const LoansLoading();
}

class LoansLoaded extends LoansState {
  final List<LoanEntryEntity> entries;
  final List<PartnerEntity> partners;
  final double totalLoaned;
  final double totalRepaid;
  final double outstanding;
  final List<PartnerBalance> partnerBalances;

  const LoansLoaded({
    required this.entries,
    required this.partners,
    required this.totalLoaned,
    required this.totalRepaid,
    required this.outstanding,
    required this.partnerBalances,
  });

  @override
  List<Object?> get props => [entries, partners];
}

class LoansError extends LoansState {
  final String message;
  const LoansError(this.message);
  @override
  List<Object?> get props => [message];
}

class PartnerBalance {
  final int partnerId;
  final String partnerName;
  final double loaned;
  final double repaid;
  final double balance;

  const PartnerBalance({
    required this.partnerId,
    required this.partnerName,
    required this.loaned,
    required this.repaid,
    required this.balance,
  });
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class LoansCubit extends Cubit<LoansState> {
  final GetLoanEntries getLoanEntries;
  final AddLoanEntry addLoanEntry;
  final UpdateLoanEntry updateLoanEntry;
  final DeleteLoanEntry deleteLoanEntry;
  final GetPartners getPartners;
  final AddPartner addPartner;
  final UpdatePartner updatePartner;
  final DeletePartner deletePartner;

  DateTime? _from;
  DateTime? _to;
  int? _partnerId;
  int? _companyId;
  String? _searchText;

  LoansCubit({
    required this.getLoanEntries,
    required this.addLoanEntry,
    required this.updateLoanEntry,
    required this.deleteLoanEntry,
    required this.getPartners,
    required this.addPartner,
    required this.updatePartner,
    required this.deletePartner,
  }) : super(const LoansInitial());

  Future<void> load({
    DateTime? from,
    DateTime? to,
    int? partnerId,
    int? companyId,
    String? searchText,
  }) async {
    _from = from;
    _to = to;
    _partnerId = partnerId;
    _companyId = companyId;
    _searchText = searchText;

    emit(const LoansLoading());

    final entriesResult = await getLoanEntries(
      from: from, to: to, partnerId: partnerId,
      companyId: companyId, searchText: searchText,
    );
    final partnersResult = await getPartners();

    entriesResult.fold(
      (f) => emit(LoansError(f.message)),
      (entries) => partnersResult.fold(
        (f) => emit(LoansError(f.message)),
        (partners) {
          final loaned = entries
              .where((e) => e.entryType == 'سلفة')
              .fold(0.0, (s, e) => s + e.amount);
          final repaid = entries
              .where((e) => e.entryType == 'سداد')
              .fold(0.0, (s, e) => s + e.amount);

          // Per-partner balance (across all time, not just filtered period)
          final balances = <PartnerBalance>[];
          for (final p in partners) {
            final pEntries = entries.where((e) => e.partnerId == p.id);
            final pLoaned = pEntries
                .where((e) => e.entryType == 'سلفة')
                .fold(0.0, (s, e) => s + e.amount);
            final pRepaid = pEntries
                .where((e) => e.entryType == 'سداد')
                .fold(0.0, (s, e) => s + e.amount);
            if (pLoaned > 0 || pRepaid > 0) {
              balances.add(PartnerBalance(
                partnerId: p.id,
                partnerName: p.name,
                loaned: pLoaned,
                repaid: pRepaid,
                balance: pLoaned - pRepaid,
              ));
            }
          }

          emit(LoansLoaded(
            entries: entries,
            partners: partners,
            totalLoaned: loaned,
            totalRepaid: repaid,
            outstanding: loaned - repaid,
            partnerBalances: balances,
          ));
        },
      ),
    );
  }

  Future<void> reload() => load(
        from: _from, to: _to, partnerId: _partnerId,
        companyId: _companyId, searchText: _searchText);

  Future<void> addEntry(LoanEntryEntity e) async =>
      (await addLoanEntry(e)).fold((f) => emit(LoansError(f.message)), (_) => reload());

  Future<void> updateEntry(LoanEntryEntity e) async =>
      (await updateLoanEntry(e)).fold((f) => emit(LoansError(f.message)), (_) => reload());

  Future<void> deleteEntry(int id) async =>
      (await deleteLoanEntry(id)).fold((f) => emit(LoansError(f.message)), (_) => reload());

  Future<void> savePartner(PartnerEntity p) async {
    final result = p.id == 0 ? await addPartner(p) : await updatePartner(p);
    result.fold((f) => emit(LoansError(f.message)), (_) => reload());
  }

  Future<void> removePartner(int id) async =>
      (await deletePartner(id)).fold((f) => emit(LoansError(f.message)), (_) => reload());
}
