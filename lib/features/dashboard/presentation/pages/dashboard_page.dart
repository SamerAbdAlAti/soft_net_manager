import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../shared/widgets/period_filter_widget.dart';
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
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    _load();
  }

  void _load() => context.read<DashboardCubit>().load(from: _from, to: _to);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة التحكم')),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: PeriodFilterWidget(
                  from: _from,
                  to: _to,
                  onFromChanged: (d) { setState(() => _from = d); _load(); },
                  onToChanged: (d) { setState(() => _to = d); _load(); },
                ),
              ),
              Expanded(
                child: switch (state) {
                  DashboardLoading() => const Center(child: CircularProgressIndicator()),
                  DashboardError(:final message) => Center(child: Text('خطأ: $message')),
                  DashboardLoaded(:final data) => _buildContent(data),
                  _ => const SizedBox(),
                },
              ),
            ],
          );
        },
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
          Row(
            children: [
              Expanded(child: SummaryCard(
                title: 'إجمالي الدخل', value: fmt(data.income),
                icon: Icons.trending_up, color: AppColors.incomeGreen,
              )),
              const SizedBox(width: 12),
              Expanded(child: SummaryCard(
                title: 'إجمالي المصروفات', value: fmt(data.totalExpenses),
                icon: Icons.trending_down, color: AppColors.expenseRed,
              )),
              const SizedBox(width: 12),
              Expanded(child: SummaryCard(
                title: 'صافي الفترة', value: fmt(data.netPeriod),
                icon: Icons.account_balance_wallet,
                color: data.netPeriod >= 0 ? AppColors.incomeGreen : AppColors.expenseRed,
              )),
              const SizedBox(width: 12),
              Expanded(child: SummaryCard(
                title: 'مصروفات التحويلات', value: fmt(data.confirmedTransfers),
                icon: Icons.swap_horiz, color: AppColors.pendingOrange,
              )),
            ],
          ),
          const SizedBox(height: 16),
          // Expense breakdown
          _sectionTitle('تفاصيل المصروفات'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: SummaryCard(
              title: 'مصروفات المعاملات', value: fmt(data.txExpenses),
              icon: Icons.receipt, color: AppColors.expenseRed,
            )),
            const SizedBox(width: 12),
            Expanded(child: SummaryCard(
              title: 'التحويلات المؤكدة', value: fmt(data.confirmedTransfers),
              icon: Icons.send, color: AppColors.pendingOrange,
            )),
            const SizedBox(width: 12),
            Expanded(child: SummaryCard(
              title: 'بطاقات زياد مرتجى', value: fmt(data.ziadTotal),
              icon: Icons.credit_card, color: Colors.purple,
            )),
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
              const Text('لا توجد حسابات', style: TextStyle(color: AppColors.textSecondary))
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
              const Text('لا توجد شركات', style: TextStyle(color: AppColors.textSecondary))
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
