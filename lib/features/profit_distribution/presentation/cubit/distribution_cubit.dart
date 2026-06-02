import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../features/loans/domain/entities/loan_entry_entity.dart';
import '../../../../features/loans/domain/entities/partner_entity.dart';
import '../../../../features/loans/domain/usecases/loans_usecases.dart';
import '../../../../features/reports/domain/usecases/reports_usecases.dart';
import '../../../../features/transactions/domain/entities/transaction_entity.dart';
import '../../../../features/transactions/domain/usecases/transaction_usecases.dart';
import '../../domain/entities/distribution_entity.dart';
import '../../domain/entities/partner_payment_entity.dart';
import '../../domain/usecases/distribution_usecases.dart';

// ── State models ──────────────────────────────────────────────────────────────

class DistributionRecord {
  final DistributionEntity distribution;
  final List<PartnerPaymentEntity> payments;
  const DistributionRecord({required this.distribution, required this.payments});

  bool get isFullyPaid => payments.isNotEmpty && payments.every((p) => p.isPaid);
}

class PartnerSharePreview {
  final PartnerEntity partner;
  final double calculatedAmount;
  final double outstandingLoan;
  const PartnerSharePreview({
    required this.partner,
    required this.calculatedAmount,
    required this.outstandingLoan,
  });
}

// ── States ────────────────────────────────────────────────────────────────────

abstract class DistributionState extends Equatable {
  const DistributionState();
  @override
  List<Object?> get props => [];
}

class DistributionInitial extends DistributionState {
  const DistributionInitial();
}

class DistributionLoading extends DistributionState {
  const DistributionLoading();
}

class DistributionLoaded extends DistributionState {
  final List<DistributionRecord> records;
  final List<PartnerEntity> partners;
  // Calculator result (null if not yet calculated)
  final double? calcNet;
  final double? calcIncome;
  final double? calcExpenses;
  final DateTime? calcFrom;
  final DateTime? calcTo;
  final List<PartnerSharePreview> previews;

  const DistributionLoaded({
    required this.records,
    required this.partners,
    this.calcNet,
    this.calcIncome,
    this.calcExpenses,
    this.calcFrom,
    this.calcTo,
    this.previews = const [],
  });

  DistributionLoaded copyWith({
    List<DistributionRecord>? records,
    List<PartnerEntity>? partners,
    double? calcNet,
    double? calcIncome,
    double? calcExpenses,
    DateTime? calcFrom,
    DateTime? calcTo,
    List<PartnerSharePreview>? previews,
  }) =>
      DistributionLoaded(
        records: records ?? this.records,
        partners: partners ?? this.partners,
        calcNet: calcNet ?? this.calcNet,
        calcIncome: calcIncome ?? this.calcIncome,
        calcExpenses: calcExpenses ?? this.calcExpenses,
        calcFrom: calcFrom ?? this.calcFrom,
        calcTo: calcTo ?? this.calcTo,
        previews: previews ?? this.previews,
      );

  @override
  List<Object?> get props => [records, partners, calcNet];
}

class DistributionError extends DistributionState {
  final String message;
  const DistributionError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class DistributionCubit extends Cubit<DistributionState> {
  final GetDistributions getDistributions;
  final AddDistribution addDistribution;
  final DeleteDistribution deleteDistribution;
  final GetPaymentsForDistribution getPaymentsForDistribution;
  final AddPayment addPayment;
  final UpdatePayment updatePayment;
  final GetReportsData getReportsData;
  final GetPartners getPartners;
  final GetPartnerLoanBalance getPartnerLoanBalance;
  final AddLoanEntry addLoanEntry;
  final AddTransaction addTransaction;

  DistributionCubit({
    required this.getDistributions,
    required this.addDistribution,
    required this.deleteDistribution,
    required this.getPaymentsForDistribution,
    required this.addPayment,
    required this.updatePayment,
    required this.getReportsData,
    required this.getPartners,
    required this.getPartnerLoanBalance,
    required this.addLoanEntry,
    required this.addTransaction,
  }) : super(const DistributionInitial());

  Future<void> load() async {
    emit(const DistributionLoading());
    final distResult = await getDistributions();
    final partnerResult = await getPartners();

    distResult.fold(
      (f) => emit(DistributionError(f.message)),
      (distributions) => partnerResult.fold(
        (f) => emit(DistributionError(f.message)),
        (partners) async {
          final records = <DistributionRecord>[];
          for (final dist in distributions) {
            final paymentsResult = await getPaymentsForDistribution(dist.id);
            final payments = paymentsResult.getOrElse(() => []);
            records.add(DistributionRecord(distribution: dist, payments: payments));
          }
          emit(DistributionLoaded(records: records, partners: partners));
        },
      ),
    );
  }

  /// Calculate net profit for a period and build partner share previews
  Future<void> calculate(DateTime from, DateTime to) async {
    final current = state;
    if (current is! DistributionLoaded) return;

    final data = await getReportsData(from: from, to: to);
    final net = (data['net'] as double?) ?? 0.0;
    final income = (data['income'] as double?) ?? 0.0;
    final expenses = (data['totalExpenses'] as double?) ?? 0.0;

    final previews = <PartnerSharePreview>[];
    for (final partner in current.partners) {
      final balanceResult = await getPartnerLoanBalance(partner.id);
      final balance = balanceResult.getOrElse(() => 0.0);
      previews.add(PartnerSharePreview(
        partner: partner,
        calculatedAmount: net * partner.sharePercentage / 100,
        outstandingLoan: balance,
      ));
    }

    emit(current.copyWith(
      calcNet: net,
      calcIncome: income,
      calcExpenses: expenses,
      calcFrom: from,
      calcTo: to,
      previews: previews,
    ));
  }

  /// Save a distribution and create pending payment records for all partners
  Future<void> createDistribution(
      DateTime from, DateTime to, double netProfit, String note) async {
    final current = state;
    if (current is! DistributionLoaded) return;

    final distResult = await addDistribution(DistributionEntity(
      id: 0,
      fromDate: from,
      toDate: to,
      totalNetProfit: netProfit,
      note: note,
      createdAt: DateTime.now(),
    ));

    await distResult.fold(
      (f) async => emit(DistributionError(f.message)),
      (dist) async {
        for (final partner in current.partners) {
          await addPayment(PartnerPaymentEntity(
            id: 0,
            distributionId: dist.id,
            partnerId: partner.id,
            sharePercentage: partner.sharePercentage,
            calculatedAmount: netProfit * partner.sharePercentage / 100,
          ));
        }
        await load();
      },
    );
  }

  /// Record a partner payment (cash + optional loan repayment)
  Future<void> payPartner({
    required PartnerPaymentEntity payment,
    required double cashPaid,
    required double loanRepayment,
    required String note,
    required int accountId,
    required int currencyId,
    int? loanCompanyId,
  }) async {
    final now = DateTime.now();
    final updated = PartnerPaymentEntity(
      id: payment.id,
      distributionId: payment.distributionId,
      partnerId: payment.partnerId,
      sharePercentage: payment.sharePercentage,
      calculatedAmount: payment.calculatedAmount,
      cashPaid: cashPaid,
      loanRepayment: loanRepayment,
      accountId: accountId,
      currencyId: currencyId,
      isPaid: true,
      paidDate: now,
      note: note,
    );

    final result = await updatePayment(updated);
    await result.fold(
      (f) async => emit(DistributionError(f.message)),
      (_) async {
        // Create expense transaction for cash paid (deducts from account balance)
        if (cashPaid > 0) {
          await addTransaction(TransactionEntity(
            id: 0,
            date: now,
            companyId: loanCompanyId ?? 0,
            accountId: accountId,
            type: 'مصروف',
            amount: cashPaid,
            currencyId: currencyId,
            description: 'تقبيض أرباح - شريك #${payment.partnerId}',
            note: note,
          ));
        }
        // Auto-create سداد loan entry if loan repayment > 0
        if (loanRepayment > 0) {
          await addLoanEntry(LoanEntryEntity(
            id: 0,
            partnerId: payment.partnerId,
            companyId: loanCompanyId ?? 0,
            currencyId: currencyId,
            amount: loanRepayment,
            date: now,
            entryType: 'سداد',
            description: 'سداد من توزيع الأرباح',
            note: note,
          ));
        }
        await load();
      },
    );
  }

  Future<void> removeDistribution(int id) async {
    (await deleteDistribution(id)).fold(
      (f) => emit(DistributionError(f.message)),
      (_) => load(),
    );
  }
}
