import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/state/date_range_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../shared/widgets/responsive_summary_row.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../../domain/usecases/dashboard_usecases.dart';
import '../cubit/dashboard_cubit.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final range = context.read<DateRangeCubit>().state;
    _from = range.from;
    _to = range.to;
    _load();
  }

  void _load() => context.read<DashboardCubit>().load(from: _from, to: _to);

  @override
  Widget build(BuildContext context) {
    return BlocListener<DateRangeCubit, DateRangeState>(
      listenWhen: (prev, curr) => curr.from != _from || curr.to != _to,
      listener: (_, state) { setState(() { _from = state.from; _to = state.to; }); _load(); },
      child: Scaffold(
        appBar: AppBar(title: const Text('لوحة التحكم')),
        body: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) {
            return switch (state) {
              DashboardLoading() => const Center(child: CircularProgressIndicator()),
              DashboardError(:final message) => Center(child: Text('خطأ: $message')),
              DashboardLoaded(:final data) => _buildContent(data),
              _ => const SizedBox(),
            };
          },
        ),
      ),
    );
  }

  Widget _buildContent(DashboardData data) {
    final fmt = NumberFormatUtils.formatAmount;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary row
          _sectionTitle('ملخص الفترة'),
          const SizedBox(height: 8),
          ResponsiveSummaryRow(cards: [
            SummaryCard(title: 'إجمالي الدخل', value: fmt(data.income),
                icon: Icons.trending_up, color: AppColors.incomeGreen),
            SummaryCard(title: 'إجمالي المصروفات', value: fmt(data.totalExpenses),
                icon: Icons.trending_down, color: AppColors.expenseRed),
            SummaryCard(title: 'صافي الفترة', value: fmt(data.netPeriod),
                icon: Icons.account_balance_wallet,
                color: data.netPeriod >= 0 ? AppColors.incomeGreen : AppColors.expenseRed),
            SummaryCard(title: 'عدد المعاملات', value: '${data.transactionCount}',
                icon: Icons.receipt_long, color: AppColors.primary),
          ]),
          const SizedBox(height: 16),
          // Income breakdown
          _sectionTitle('تفاصيل الدخل'),
          const SizedBox(height: 8),
          ResponsiveSummaryRow(cards: [
            SummaryCard(title: 'دخل المعاملات', value: fmt(data.txIncome),
                icon: Icons.receipt, color: AppColors.incomeGreen),
            SummaryCard(title: 'إيرادات الحوالات المؤكدة', value: fmt(data.confirmedTransfers),
                icon: Icons.send, color: Colors.teal),
            if (data.repaymentIncome > 0)
              SummaryCard(title: 'إجمالي السداد', value: fmt(data.repaymentIncome),
                  icon: Icons.payments_outlined, color: Colors.cyan),
            if (data.loanIncome > 0)
              SummaryCard(title: 'رصيد سلف الشركاء', value: fmt(data.loanIncome),
                  icon: Icons.person_add_alt, color: Colors.orange),
          ]),
          const SizedBox(height: 16),
          // Expense breakdown
          _sectionTitle('تفاصيل المصروفات'),
          const SizedBox(height: 8),
          ResponsiveSummaryRow(cards: [
            SummaryCard(title: 'مصروفات المعاملات', value: fmt(data.txExpenses),
                icon: Icons.receipt_long, color: AppColors.expenseRed),
            SummaryCard(title: 'فواتير البطاقات', value: fmt(data.ziadTotal),
                icon: Icons.credit_card, color: Colors.purple),
          ]),
          const SizedBox(height: 16),
          // Total balance
          _buildBalanceCard(data),
          const SizedBox(height: 16),
          // Account and company balances in two columns
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildAccountsTable(data)),
              const SizedBox(width: 16),
              Expanded(child: _buildCompaniesTable(data)),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(DashboardData data) {
    final bal = data.totalBalance;
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.account_balance, color: Colors.white, size: 40),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الرصيد النقدي الفعلي الكلي',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '${NumberFormatUtils.formatAmount(bal)} ₪',
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountsTable(DashboardData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('أرصدة الحسابات'),
            const SizedBox(height: 8),
            if (data.accounts.isEmpty)
              Text('لا توجد حسابات', style: TextStyle(color: context.colors.textSecondary))
            else
              ...data.accounts.map((account) {
                final bal = data.accountBalances[account.id] ?? 0;
                return _balanceRow(account.name, bal);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildCompaniesTable(DashboardData data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('أرصدة الشركات'),
            const SizedBox(height: 8),
            if (data.companies.isEmpty)
              Text('لا توجد شركات', style: TextStyle(color: context.colors.textSecondary))
            else
              ...data.companies.map((company) {
                final bal = data.companyBalances[company.id] ?? 0;
                return _balanceRow(company.name, bal);
              }),
          ],
        ),
      ),
    );
  }

  Widget _balanceRow(String name, double balance) {
    final color = balance >= 0 ? AppColors.incomeGreen : AppColors.expenseRed;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontSize: 13)),
          Text(
            NumberFormatUtils.formatAmount(balance),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary));
  }
}
