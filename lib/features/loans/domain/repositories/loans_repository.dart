import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/loan_entry_entity.dart';
import '../entities/partner_entity.dart';

abstract class LoansRepository {
  // Partners
  Future<Either<Failure, List<PartnerEntity>>> getPartners({bool activeOnly = false});
  Future<Either<Failure, PartnerEntity>> addPartner(PartnerEntity partner);
  Future<Either<Failure, PartnerEntity>> updatePartner(PartnerEntity partner);
  Future<Either<Failure, void>> deletePartner(int id);

  // Loan entries
  Future<Either<Failure, List<LoanEntryEntity>>> getLoanEntries({
    DateTime? from,
    DateTime? to,
    int? partnerId,
    int? companyId,
    String? searchText,
  });
  Future<Either<Failure, LoanEntryEntity>> addLoanEntry(LoanEntryEntity entry);
  Future<Either<Failure, LoanEntryEntity>> updateLoanEntry(LoanEntryEntity entry);
  Future<Either<Failure, void>> deleteLoanEntry(int id);

  // Returns total loaned minus total repaid for a partner (all time)
  Future<Either<Failure, double>> getPartnerLoanBalance(int partnerId);

  // Returns total repayments (سداد) for all partners — optional date range
  Future<Either<Failure, double>> getTotalRepayments({DateTime? from, DateTime? to});

  // Returns total outstanding balance across ALL partners (all time)
  Future<Either<Failure, double>> getTotalOutstandingBalance();
}
