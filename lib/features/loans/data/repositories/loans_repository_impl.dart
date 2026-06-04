import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/loan_entry_entity.dart';
import '../../domain/entities/partner_entity.dart';
import '../../domain/repositories/loans_repository.dart';
import '../datasources/loans_local_datasource.dart';
import '../models/loan_entry_ob.dart';
import '../models/partner_ob.dart';

class LoansRepositoryImpl implements LoansRepository {
  final LoansLocalDatasource datasource;
  LoansRepositoryImpl(this.datasource);

  // ── Partners ────────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<PartnerEntity>>> getPartners({bool activeOnly = false}) async {
    try {
      return Right(datasource.getPartners(activeOnly: activeOnly).map(_mapPartner).toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PartnerEntity>> addPartner(PartnerEntity partner) async {
    try {
      final ob = _toPartnerOb(partner);
      final id = datasource.putPartner(ob);
      return Right(_mapPartner(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PartnerEntity>> updatePartner(PartnerEntity partner) async {
    try {
      final existing = datasource.getPartner(partner.id) ?? _toPartnerOb(partner);
      existing
        ..name = partner.name
        ..phone = partner.phone
        ..sharePercentage = partner.sharePercentage
        ..isActive = partner.isActive;
      datasource.putPartner(existing);
      return Right(partner);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePartner(int id) async {
    try {
      final ob = datasource.getPartner(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putPartner(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ── Loan entries ────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<LoanEntryEntity>>> getLoanEntries({
    DateTime? from, DateTime? to, int? partnerId, int? companyId, String? searchText,
  }) async {
    try {
      return Right(datasource
          .getLoanEntries(from: from, to: to, partnerId: partnerId,
              companyId: companyId, searchText: searchText)
          .map(_mapEntry)
          .toList());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, LoanEntryEntity>> addLoanEntry(LoanEntryEntity entry) async {
    try {
      final ob = _toEntryOb(entry);
      final id = datasource.putLoanEntry(ob);
      return Right(_mapEntry(ob..id = id));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, LoanEntryEntity>> updateLoanEntry(LoanEntryEntity entry) async {
    try {
      final existing = datasource.getLoanEntry(entry.id) ?? _toEntryOb(entry);
      existing
        ..partnerId = entry.partnerId
        ..companyId = entry.companyId
        ..currencyId = entry.currencyId
        ..amount = entry.amount
        ..date = entry.date
        ..entryType = entry.entryType
        ..description = entry.description
        ..note = entry.note
        ..externalName = entry.externalName;
      datasource.putLoanEntry(existing);
      return Right(entry);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLoanEntry(int id) async {
    try {
      final ob = datasource.getLoanEntry(id);
      if (ob != null) {
        ob.isDeleted = true;
        datasource.putLoanEntry(ob);
      }
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getPartnerLoanBalance(int partnerId) async {
    try {
      return Right(datasource.getPartnerLoanBalance(partnerId));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalRepayments(
      {DateTime? from, DateTime? to}) async {
    try {
      return Right(datasource.getTotalRepayments(from: from, to: to));
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, double>> getTotalOutstandingBalance() async {
    try {
      return Right(datasource.getTotalOutstandingBalance());
    } catch (e) {
      return Left(DatabaseFailure(e.toString()));
    }
  }

  // ── Mappers ─────────────────────────────────────────────────────────────────

  PartnerEntity _mapPartner(PartnerOb ob) => PartnerEntity(
        id: ob.id, name: ob.name, phone: ob.phone,
        sharePercentage: ob.sharePercentage,
        isActive: ob.isActive, isDeleted: ob.isDeleted);

  PartnerOb _toPartnerOb(PartnerEntity e) => PartnerOb(
        name: e.name, phone: e.phone, sharePercentage: e.sharePercentage,
        isActive: e.isActive)..id = e.id;

  LoanEntryEntity _mapEntry(LoanEntryOb ob) => LoanEntryEntity(
        id: ob.id, partnerId: ob.partnerId, companyId: ob.companyId,
        currencyId: ob.currencyId, amount: ob.amount, date: ob.date,
        entryType: ob.entryType, description: ob.description,
        note: ob.note, externalName: ob.externalName, isDeleted: ob.isDeleted);

  LoanEntryOb _toEntryOb(LoanEntryEntity e) => LoanEntryOb(
        partnerId: e.partnerId, companyId: e.companyId, currencyId: e.currencyId,
        amount: e.amount, date: e.date, entryType: e.entryType,
        description: e.description, note: e.note,
        externalName: e.externalName)..id = e.id;
}
