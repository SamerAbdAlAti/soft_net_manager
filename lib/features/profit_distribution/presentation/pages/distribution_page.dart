import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/form_fields/amount_field.dart';
import '../../../../shared/widgets/period_filter_widget.dart';
import '../../../../shared/widgets/responsive_summary_row.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../../../../features/loans/domain/entities/partner_entity.dart' show PartnerEntity;
import '../../domain/entities/partner_payment_entity.dart';
import '../cubit/distribution_cubit.dart';

class DistributionPage extends StatefulWidget {
  const DistributionPage({super.key});
  @override
  State<DistributionPage> createState() => _DistributionPageState();
}

class _DistributionPageState extends State<DistributionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late DateTime _from, _to;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    context.read<DistributionCubit>().load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LookupsCubit>()..loadAll(),
      child: Builder(builder: (ctx) {
        final lookups = ctx.watch<LookupsCubit>().state;
        return Scaffold(
          appBar: AppBar(
            title: const Text('توزيع الأرباح'),
            bottom: TabBar(
              controller: _tabCtrl,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.white,
              tabs: const [
                Tab(icon: Icon(Icons.calculate), text: 'توزيع جديد'),
                Tab(icon: Icon(Icons.history), text: 'السجل'),
              ],
            ),
          ),
          body: Column(
            children: [
              // ── Shared period filter — visible on all tabs ──────────────
              Container(
                decoration: BoxDecoration(
                  color: context.colors.card,
                  border: Border(
                    bottom: BorderSide(color: context.colors.divider),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: PeriodFilterWidget(
                  from: _from, to: _to,
                  onFromChanged: (d) => setState(() => _from = d),
                  onToChanged: (d) => setState(() => _to = d),
                ),
              ),
              // ── Tab content ─────────────────────────────────────────────
              Expanded(
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _CalculatorTab(from: _from, to: _to, lookups: lookups),
                    _HistoryTab(lookups: lookups),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ─── Tab 1: Calculator ────────────────────────────────────────────────────────

class _CalculatorTab extends StatelessWidget {
  final DateTime from;
  final DateTime to;
  final LookupsState lookups;

  const _CalculatorTab({
    required this.from, required this.to,
    required this.lookups,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DistributionCubit, DistributionState>(
      builder: (ctx, state) {
        if (state is DistributionLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DistributionError) {
          return Center(child: Text('خطأ: ${state.message}'));
        }
        if (state is! DistributionLoaded) return const SizedBox();

        final fmt = NumberFormatUtils.formatAmount;
        final totalPercent = state.partners
            .fold(0.0, (s, p) => s + p.sharePercentage);
        final opts = state.options;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Calculate button
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.calculate),
                      label: const Text('احسب الأرباح', style: TextStyle(fontSize: 15)),
                      onPressed: () =>
                          ctx.read<DistributionCubit>().calculate(from, to),
                    ),
                  ),
                ]),
              ),
            ),

            const SizedBox(height: 12),

            // ── Calculation Options ────────────────────────────────────────
            Card(
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Icon(
                    Icons.tune,
                    color: opts.hasAnyOption ? AppColors.primary : Colors.grey,
                    size: 20,
                  ),
                  title: Row(children: [
                    Text(
                      'خيارات الحساب',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: opts.hasAnyOption ? AppColors.primary : context.colors.textPrimary,
                      ),
                    ),
                    if (opts.hasAnyOption) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${[opts.includeLoansAsIncome, opts.includeAllTransfers, opts.excludeZiadCards].where((v) => v).length} مفعّل',
                          style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ]),
                  children: [
                    const Divider(height: 1),
                    SwitchListTile(
                      dense: true,
                      activeThumbColor: AppColors.primary,
                      title: const Text('تضمين أرصدة سلف الشركاء كدخل',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                          'يُضاف إجمالي ما يَدين به الشركاء إلى الدخل',
                          style: TextStyle(fontSize: 11)),
                      value: opts.includeLoansAsIncome,
                      onChanged: (v) => ctx.read<DistributionCubit>()
                          .setCalcOptions(opts.copyWith(includeLoansAsIncome: v)),
                    ),
                    SwitchListTile(
                      dense: true,
                      activeThumbColor: AppColors.primary,
                      title: const Text('تضمين الحوالات غير المؤكدة كدخل',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                          'إضافة الحوالات المعلقة (لم يتم التحويل) إلى الدخل',
                          style: TextStyle(fontSize: 11)),
                      value: opts.includeAllTransfers,
                      onChanged: (v) => ctx.read<DistributionCubit>()
                          .setCalcOptions(opts.copyWith(includeAllTransfers: v)),
                    ),
                    SwitchListTile(
                      dense: true,
                      activeThumbColor: AppColors.primary,
                      title: const Text('استبعاد فواتير البطاقات من المصروفات',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                          'عدم احتساب مصروفات فواتير البطاقات في الحساب',
                          style: TextStyle(fontSize: 11)),
                      value: opts.excludeZiadCards,
                      onChanged: (v) => ctx.read<DistributionCubit>()
                          .setCalcOptions(opts.copyWith(excludeZiadCards: v)),
                    ),
                    if (opts.hasAnyOption)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.pendingOrange.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.pendingOrange.withValues(alpha: 0.4)),
                          ),
                          child: const Row(children: [
                            Icon(Icons.info_outline, size: 13, color: AppColors.pendingOrange),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'اضغط "احسب الأرباح" لتطبيق الخيارات المحددة على الحساب.',
                                style: TextStyle(fontSize: 11, color: AppColors.pendingOrange),
                              ),
                            ),
                          ]),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (state.calcNet != null) ...[
              const SizedBox(height: 16),
              // Summary
              ResponsiveSummaryRow(cards: [
                SummaryCard(title: 'إجمالي الدخل',
                  value: fmt(state.calcIncome ?? 0),
                  icon: Icons.trending_up, color: AppColors.incomeGreen),
                SummaryCard(title: 'إجمالي المصروفات',
                  value: fmt(state.calcExpenses ?? 0),
                  icon: Icons.trending_down, color: AppColors.expenseRed),
                SummaryCard(title: 'الصافي القابل للتوزيع',
                  value: fmt(state.calcNet!),
                  icon: Icons.account_balance_wallet,
                  color: state.calcNet! >= 0 ? AppColors.pendingOrange : AppColors.expenseRed),
              ]),

              // Adjustments breakdown (shown when any option was active)
              if (state.calcLoanIncome > 0 || state.calcExtraTransferIncome > 0 || state.calcExcludedZiad > 0) ...[
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  color: AppColors.primary.withValues(alpha: 0.05),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Icon(Icons.tune, size: 13, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text('تفاصيل تعديلات الحساب',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ]),
                      const SizedBox(height: 6),
                      if (state.calcLoanIncome > 0)
                        _AdjustmentRow(
                          icon: Icons.person_add_alt,
                          label: 'سلف الشركاء المضافة كدخل',
                          value: '+${fmt(state.calcLoanIncome)}',
                          color: AppColors.incomeGreen,
                        ),
                      if (state.calcExtraTransferIncome > 0)
                        _AdjustmentRow(
                          icon: Icons.swap_horiz,
                          label: 'حوالات غير مؤكدة مضافة',
                          value: '+${fmt(state.calcExtraTransferIncome)}',
                          color: AppColors.incomeGreen,
                        ),
                      if (state.calcExcludedZiad > 0)
                        _AdjustmentRow(
                          icon: Icons.credit_card_off,
                          label: 'فواتير بطاقات مستبعدة',
                          value: '-${fmt(state.calcExcludedZiad)}',
                          color: Colors.orange,
                        ),
                    ]),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Warnings
              if (totalPercent != 100)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.pendingOrange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.pendingOrange),
                  ),
                  child: Row(children: [
                    const Icon(Icons.warning_amber, color: AppColors.pendingOrange),
                    const SizedBox(width: 8),
                    Text(
                      'مجموع النسب = ${totalPercent.toStringAsFixed(1)}% (يجب أن يكون 100%)',
                      style: const TextStyle(color: AppColors.pendingOrange),
                    ),
                  ]),
                ),

              if (state.partners.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('لا يوجد شركاء — أضف الشركاء من صفحة السلف والديون',
                      style: TextStyle(color: Colors.grey)),
                )
              else ...[
                const SizedBox(height: 8),
                const Text('حصص الشركاء',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Table(
                          columnWidths: const {
                            0: FlexColumnWidth(2),
                            1: FlexColumnWidth(1),
                            2: FlexColumnWidth(1.5),
                            3: FlexColumnWidth(1.5),
                            4: FlexColumnWidth(1.5),
                          },
                          children: [
                            _tableHeader(context,
                                ['الشريك', 'النسبة', 'الحصة', 'الديون', 'الصافي النقدي']),
                            ...state.previews.map((p) {
                              final netCash = (p.calculatedAmount - p.outstandingLoan)
                                  .clamp(0.0, double.infinity);
                              return _tableRow(context, [
                                p.partner.name,
                                '${p.partner.sharePercentage.toStringAsFixed(1)}%',
                                fmt(p.calculatedAmount),
                                fmt(p.outstandingLoan),
                                fmt(netCash),
                              ],
                              loanColor: p.outstandingLoan > 0 ? AppColors.expenseRed : null,
                              netCashColor: p.outstandingLoan > 0 ? AppColors.incomeGreen : null);
                            }),
                          ],
                        ),
                        if (state.previews.any((p) => p.outstandingLoan > 0)) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.pendingOrange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.pendingOrange.withValues(alpha: 0.4)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.info_outline, size: 14, color: AppColors.pendingOrange),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'الصافي النقدي = الحصة المحسوبة − رصيد الديون. سيتم خصم الديون تلقائياً عند التقبيض.',
                                  style: TextStyle(fontSize: 11, color: AppColors.pendingOrange),
                                ),
                              ),
                            ]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                _CreateDistributionButton(
                  from: from, to: to,
                  netProfit: state.calcNet!,
                  canCreate: totalPercent == 100 && state.partners.isNotEmpty,
                ),
              ],
            ],
          ]),
        );
      },
    );
  }
}

class _CreateDistributionButton extends StatelessWidget {
  final DateTime from;
  final DateTime to;
  final double netProfit;
  final bool canCreate;
  const _CreateDistributionButton(
      {required this.from, required this.to,
       required this.netProfit, required this.canCreate});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: canCreate ? AppColors.incomeGreen : Colors.grey,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        icon: const Icon(Icons.savings),
        label: const Text('إنشاء توزيع وحفظه', style: TextStyle(fontSize: 15)),
        onPressed: canCreate
            ? () async {
                final noteCtrl = TextEditingController();
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('تأكيد إنشاء التوزيع'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        'الفترة: ${DateFormatUtils.formatDate(from)} – ${DateFormatUtils.formatDate(to)}\n'
                        'الصافي: ${NumberFormatUtils.formatAmount(netProfit)}',
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
                      ),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('إلغاء')),
                      ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('إنشاء')),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  context.read<DistributionCubit>().createDistribution(
                        from, to, netProfit, noteCtrl.text);
                }
              }
            : null,
      ),
    );
  }
}

// ─── Tab 2: History ───────────────────────────────────────────────────────────

class _HistoryTab extends StatelessWidget {
  final LookupsState lookups;
  const _HistoryTab({required this.lookups});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DistributionCubit, DistributionState>(
      builder: (ctx, state) {
        if (state is DistributionLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DistributionError) {
          return Center(child: Text('خطأ: ${state.message}'));
        }
        if (state is! DistributionLoaded || state.records.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.history, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text('لا توجد توزيعات', style: TextStyle(color: ctx.colors.textSecondary)),
            ]),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: state.records.length,
          itemBuilder: (_, i) {
            final record = state.records[i];
            return _DistributionCard(
              record: record,
              partners: state.partners,
              lookups: lookups,
            );
          },
        );
      },
    );
  }
}

class _DistributionCard extends StatefulWidget {
  final DistributionRecord record;
  final List<PartnerEntity> partners;
  final LookupsState lookups;
  const _DistributionCard(
      {required this.record, required this.partners, required this.lookups});
  @override
  State<_DistributionCard> createState() => _DistributionCardState();
}

class _DistributionCardState extends State<_DistributionCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final rec = widget.record;
    final fmt = NumberFormatUtils.formatAmount;
    final paidCount = rec.payments.where((p) => p.isPaid).length;
    final isComplete = rec.isFullyPaid;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Icon(
                isComplete ? Icons.check_circle : Icons.pending,
                color: isComplete ? AppColors.incomeGreen : AppColors.pendingOrange,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${DateFormatUtils.formatDate(rec.distribution.fromDate)} – '
                    '${DateFormatUtils.formatDate(rec.distribution.toDate)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'الصافي: ${fmt(rec.distribution.totalNetProfit)}  |  '
                    'مقبوض: $paidCount / ${rec.payments.length}',
                    style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                  ),
                  if (rec.distribution.note.isNotEmpty)
                    Text(rec.distribution.note,
                        style: TextStyle(fontSize: 11, color: context.colors.textSecondary)),
                ]),
              ),
              // Delete button
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                color: AppColors.expenseRed,
                onPressed: () async {
                  if (await showConfirmDialog(context)) {
                    if (context.mounted) {
                      context.read<DistributionCubit>().removeDistribution(rec.distribution.id);
                    }
                  }
                },
              ),
              Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
        ),

        // Payment rows (expandable)
        if (_expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(children: [
              const Divider(),
              ...rec.payments.map((payment) {
                final partner = widget.partners
                    .where((p) => p.id == payment.partnerId)
                    .firstOrNull;
                return _PaymentRow(
                  payment: payment,
                  partnerName: partner?.name ?? '—',
                  lookups: widget.lookups,
                );
              }),
            ]),
          ),
      ]),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  final PartnerPaymentEntity payment;
  final String partnerName;
  final LookupsState lookups;
  const _PaymentRow(
      {required this.payment, required this.partnerName, required this.lookups});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final isPaid = payment.isPaid;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(
          isPaid ? Icons.check_circle_outline : Icons.radio_button_unchecked,
          color: isPaid ? AppColors.incomeGreen : Colors.grey,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(partnerName,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(width: 6),
              Text('${payment.sharePercentage.toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 11, color: context.colors.textSecondary)),
            ]),
            Row(children: [
              Text('مستحق: ${fmt(payment.calculatedAmount)}',
                  style: const TextStyle(fontSize: 12)),
              if (isPaid) ...[
                const SizedBox(width: 8),
                Text('نقداً: ${fmt(payment.cashPaid)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.incomeGreen)),
                if (payment.loanRepayment > 0) ...[
                  const SizedBox(width: 8),
                  Text('سداد ديون: ${fmt(payment.loanRepayment)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.pendingOrange)),
                ],
                if (payment.remaining > 0) ...[
                  const SizedBox(width: 8),
                  Text('متبقي: ${fmt(payment.remaining)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.expenseRed)),
                ],
              ],
            ]),
            if (isPaid && payment.paidDate != null)
              Text('تاريخ التقبيض: ${DateFormatUtils.formatDate(payment.paidDate!)}',
                  style: TextStyle(fontSize: 11, color: context.colors.textSecondary)),
          ]),
        ),
        if (!isPaid)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            icon: const Icon(Icons.payments, size: 16),
            label: const Text('تقبيض', style: TextStyle(fontSize: 12)),
            onPressed: () => _openPayDialog(context),
          ),
      ]),
    );
  }

  Future<void> _openPayDialog(BuildContext ctx) async {
    final loanBalance = await ctx.read<DistributionCubit>()
        .fetchPartnerLoanBalance(payment.partnerId);
    if (!ctx.mounted) return;
    showDialog(
      context: ctx,
      builder: (_) => _PayDialog(
        payment: payment,
        partnerName: partnerName,
        outstandingLoan: loanBalance,
        lookups: lookups,
        onPay: ({required cash, required loanRep, required note,
            required accountId, required currencyId, required companyId}) {
          ctx.read<DistributionCubit>().payPartner(
            payment: payment,
            cashPaid: cash,
            loanRepayment: loanRep,
            note: note,
            accountId: accountId ?? 0,
            currencyId: currencyId ?? 0,
            loanCompanyId: companyId,
          );
        },
      ),
    );
  }
}

// ─── Payment Dialog ───────────────────────────────────────────────────────────

class _PayDialog extends StatefulWidget {
  final PartnerPaymentEntity payment;
  final String partnerName;
  final double outstandingLoan;
  final LookupsState lookups;
  final Function({
    required double cash,
    required double loanRep,
    required String note,
    required int? accountId,
    required int? currencyId,
    required int? companyId,
  }) onPay;

  const _PayDialog({
    required this.payment,
    required this.partnerName,
    required this.outstandingLoan,
    required this.lookups,
    required this.onPay,
  });

  @override
  State<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<_PayDialog> {
  final _cashCtrl = TextEditingController();
  final _loanCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int? _accountId;
  int? _currencyId;
  int? _companyId;

  double get _cash => double.tryParse(_cashCtrl.text) ?? 0;
  double get _loan => double.tryParse(_loanCtrl.text) ?? 0;
  double get _remaining => widget.payment.calculatedAmount - _cash - _loan;

  @override
  void initState() {
    super.initState();
    final loaded = widget.lookups is LookupsLoaded
        ? widget.lookups as LookupsLoaded
        : null;
    // تعبئة تلقائية: خصم الديون أولاً، والباقي نقداً
    final loan = widget.outstandingLoan
        .clamp(0.0, widget.payment.calculatedAmount);
    final cash = widget.payment.calculatedAmount - loan;
    _loanCtrl.text = loan > 0 ? loan.toStringAsFixed(2) : '';
    _cashCtrl.text = cash.toStringAsFixed(2);
    // Defaults
    final shekel = loaded?.activeCurrencies
        .where((c) => c.name == 'شيكل')
        .firstOrNull;
    _currencyId = shekel?.id ?? loaded?.activeCurrencies.firstOrNull?.id;
    _accountId = loaded?.activeAccounts.firstOrNull?.id;
    _companyId = loaded?.activeCompanies.firstOrNull?.id;
    _cashCtrl.addListener(() => setState(() {}));
    _loanCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cashCtrl.dispose();
    _loanCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final loaded =
        widget.lookups is LookupsLoaded ? widget.lookups as LookupsLoaded : null;
    final isValid = _cash >= 0 && _loan >= 0 &&
        (_cash + _loan) <= widget.payment.calculatedAmount + 0.001;

    return AlertDialog(
      title: Text('تقبيض — ${widget.partnerName}'),
      content: SizedBox(
        width: 480,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Info row
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _infoItem('الحصة المستحقة', fmt(widget.payment.calculatedAmount),
                  AppColors.primary),
              _infoItem('النسبة', '${widget.payment.sharePercentage.toStringAsFixed(1)}%',
                  AppColors.pendingOrange),
              if (widget.outstandingLoan > 0)
                _infoItem('رصيد الديون', fmt(widget.outstandingLoan),
                    AppColors.expenseRed),
            ]),
          ),
          const SizedBox(height: 16),

          // Cash amount
          AmountField(label: 'المبلغ النقدي', controller: _cashCtrl),
          const SizedBox(height: 12),

          // Loan repayment
          AmountField(label: 'سداد من الديون', controller: _loanCtrl),
          const SizedBox(height: 4),
          if (_loan > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                const SizedBox(width: 8),
                Text('سيتم خصم ${fmt(_loan)} تلقائياً من رصيد الديون',
                    style: const TextStyle(fontSize: 11, color: AppColors.pendingOrange)),
              ]),
            ),

          // Remaining indicator
          Row(children: [
            Text(
              'المتبقي: ${fmt(_remaining.clamp(0, double.infinity))}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: _remaining < -0.001
                    ? AppColors.expenseRed
                    : _remaining > 0
                        ? AppColors.pendingOrange
                        : AppColors.incomeGreen,
              ),
            ),
            if (_remaining < -0.001) ...[
              const SizedBox(width: 6),
              const Icon(Icons.error_outline, size: 14, color: AppColors.expenseRed),
              const Text(' المبلغ يتجاوز الحصة',
                  style: TextStyle(fontSize: 11, color: AppColors.expenseRed)),
            ],
          ]),
          const SizedBox(height: 12),

          // Account, currency, company (always shown for audit trail)
          if (loaded != null) ...[
            Row(children: [
              Expanded(child: DropdownButtonFormField<int?>(
                key: ValueKey(_accountId),
                initialValue: _accountId,
                decoration: const InputDecoration(labelText: 'الحساب', isDense: true),
                items: loaded.activeAccounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _accountId = v),
              )),
              const SizedBox(width: 12),
              Expanded(child: DropdownButtonFormField<int?>(
                key: ValueKey(_currencyId),
                initialValue: _currencyId,
                decoration: const InputDecoration(labelText: 'العملة', isDense: true),
                items: loaded.activeCurrencies
                    .map((c) => DropdownMenuItem(
                        value: c.id, child: Text('${c.name} ${c.symbol}')))
                    .toList(),
                onChanged: (v) => setState(() => _currencyId = v),
              )),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              key: ValueKey(_companyId),
              initialValue: _companyId,
              decoration: const InputDecoration(labelText: 'الشركة', isDense: true),
              items: [
                const DropdownMenuItem(value: null, child: Text('—')),
                ...loaded.activeCompanies.map((c) =>
                    DropdownMenuItem(value: c.id, child: Text(c.name))),
              ],
              onChanged: (v) => setState(() => _companyId = v),
            ),
            const SizedBox(height: 12),
          ],

          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'ملاحظة'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton.icon(
          icon: const Icon(Icons.check),
          label: const Text('تأكيد التقبيض'),
          onPressed: isValid
              ? () {
                  widget.onPay(
                    cash: _cash,
                    loanRep: _loan,
                    note: _noteCtrl.text,
                    accountId: _accountId,
                    currencyId: _currencyId,
                    companyId: _companyId,
                  );
                  Navigator.pop(context);
                }
              : null,
        ),
      ],
    );
  }

  Widget _infoItem(String label, String value, Color color) {
    return Column(children: [
      Text(label, style: TextStyle(fontSize: 11, color: context.colors.textSecondary)),
      const SizedBox(height: 2),
      Text(value,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
    ]);
  }
}

// ─── Shared helpers ───────────────────────────────────────────────────────────

TableRow _tableHeader(BuildContext context, List<String> labels) {
  return TableRow(
    decoration: BoxDecoration(color: context.colors.headerBg),
    children: labels.map((l) => Padding(
      padding: const EdgeInsets.all(8),
      child: Text(l,
          style: const TextStyle(fontWeight: FontWeight.bold,
              fontSize: 13, color: AppColors.primary)),
    )).toList(),
  );
}

// ─── Adjustment row widget (used in options breakdown) ────────────────────────

class _AdjustmentRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _AdjustmentRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(label,
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
        ),
        Text(value,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      ]),
    );
  }
}

TableRow _tableRow(BuildContext context, List<String> values,
    {Color? loanColor, Color? netCashColor}) {
  return TableRow(
    children: values.asMap().entries.map((e) {
      final isLoan    = loanColor    != null && e.key == values.length - 2;
      final isNetCash = netCashColor != null && e.key == values.length - 1;
      final color = isNetCash ? netCashColor
          : isLoan ? loanColor
          : context.colors.textPrimary;
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Text(e.value,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: (isLoan || isNetCash) ? FontWeight.bold : FontWeight.normal,
            )),
      );
    }).toList(),
  );
}
