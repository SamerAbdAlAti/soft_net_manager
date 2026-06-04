import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/loan_entry_entity.dart';
import '../entities/partner_entity.dart';
import '../repositories/loans_repository.dart';

// ── Partners ──────────────────────────────────────────────────────────────────

class GetPartners {
  final LoansRepository repository;
  GetPartners(this.repository);
  Future<Either<Failure, List<PartnerEntity>>> call({bool activeOnly = false}) =>
      repository.getPartners(activeOnly: activeOnly);
}

class AddPartner {
  final LoansRepository repository;
  AddPartner(this.repository);
  Future<Either<Failure, PartnerEntity>> call(PartnerEntity p) => repository.addPartner(p);
}

class UpdatePartner {
  final LoansRepository repository;
  UpdatePartner(this.repository);
  Future<Either<Failure, PartnerEntity>> call(PartnerEntity p) => repository.updatePartner(p);
}

class DeletePartner {
  final LoansRepository repository;
  DeletePartner(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deletePartner(id);
}

// ── Loan entries ──────────────────────────────────────────────────────────────

class GetLoanEntries {
  final LoansRepository repository;
  GetLoanEntries(this.repository);
  Future<Either<Failure, List<LoanEntryEntity>>> call({
    DateTime? from,
    DateTime? to,
    int? partnerId,
    int? companyId,
    String? searchText,
  }) =>
      repository.getLoanEntries(
          from: from, to: to, partnerId: partnerId,
          companyId: companyId, searchText: searchText);
}

class AddLoanEntry {
  final LoansRepository repository;
  AddLoanEntry(this.repository);
  Future<Either<Failure, LoanEntryEntity>> call(LoanEntryEntity e) =>
      repository.addLoanEntry(e);
}

class UpdateLoanEntry {
  final LoansRepository repository;
  UpdateLoanEntry(this.repository);
  Future<Either<Failure, LoanEntryEntity>> call(LoanEntryEntity e) =>
      repository.updateLoanEntry(e);
}

class DeleteLoanEntry {
  final LoansRepository repository;
  DeleteLoanEntry(this.repository);
  Future<Either<Failure, void>> call(int id) => repository.deleteLoanEntry(id);
}

class GetPartnerLoanBalance {
  final LoansRepository repository;
  GetPartnerLoanBalance(this.repository);
  Future<Either<Failure, double>> call(int partnerId) =>
      repository.getPartnerLoanBalance(partnerId);
}

class GetTotalLoanBalance {
  final LoansRepository repository;
  GetTotalLoanBalance(this.repository);
  Future<Either<Failure, double>> call() =>
      repository.getTotalOutstandingBalance();
}

class GetTotalRepayments {
  final LoansRepository repository;
  GetTotalRepayments(this.repository);
  Future<Either<Failure, double>> call({DateTime? from, DateTime? to}) =>
      repository.getTotalRepayments(from: from, to: to);
}
