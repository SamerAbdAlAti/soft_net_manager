import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../../../shared/widgets/image_viewer_widget.dart';
import '../../../../shared/widgets/period_filter_widget.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../cubit/linked_outflows_cubit.dart';

class LinkedOutflowsPage extends StatefulWidget {
  const LinkedOutflowsPage({super.key});
  @override
  State<LinkedOutflowsPage> createState() => _LinkedOutflowsPageState();
}

class _LinkedOutflowsPageState extends State<LinkedOutflowsPage> {
  late DateTime _from, _to;

  @override
  void initState() {
    super.initState();
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    _load();
  }

  void _load() => context.read<LinkedOutflowsCubit>().load(from: _from, to: _to);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LookupsCubit>()..loadAll(),
      child: Builder(builder: (ctx) {
        final lookups = ctx.watch<LookupsCubit>().state;
        return Scaffold(
          appBar: AppBar(title: const Text('الصادرات المرتبطة')),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: PeriodFilterWidget(from: _from, to: _to,
                onFromChanged: (d) { setState(() => _from = d); _load(); },
                onToChanged: (d) { setState(() => _to = d); _load(); }),
            ),
            Expanded(child: BlocBuilder<LinkedOutflowsCubit, LinkedOutflowsState>(
              builder: (context, state) {
                if (state is LinkedOutflowsLoading) return const Center(child: CircularProgressIndicator());
                if (state is LinkedOutflowsError) return Center(child: Text('خطأ: ${state.message}'));
                if (state is! LinkedOutflowsLoaded) return const SizedBox();
                final loaded = lookups is LookupsLoaded ? lookups : null;
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // Summary cards
                    Row(children: [
                      Expanded(child: SummaryCard(
                        title: 'صادر التحويلات المؤكدة',
                        value: NumberFormatUtils.formatAmount(state.transferTotal),
                        icon: Icons.send, color: AppColors.pendingOrange,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: SummaryCard(
                        title: 'إجمالي زياد مرتجى',
                        value: NumberFormatUtils.formatAmount(state.ziadTotal),
                        icon: Icons.credit_card, color: Colors.purple,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: SummaryCard(
                        title: 'الإجمالي الكلي',
                        value: NumberFormatUtils.formatAmount(state.grandTotal),
                        icon: Icons.account_balance, color: AppColors.expenseRed,
                      )),
                    ]),
                    const SizedBox(height: 20),
                    // Confirmed transfers
                    const Text('التحويلات المؤكدة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    const SizedBox(height: 8),
                    if (state.confirmedTransfers.isEmpty)
                      Padding(padding: const EdgeInsets.all(16), child: Text('لا توجد تحويلات مؤكدة', style: TextStyle(color: context.colors.textSecondary)))
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 12,
                          columns: const [
                            DataColumn(label: Text('التاريخ')),
                            DataColumn(label: Text('من')),
                            DataColumn(label: Text('المبلغ'), numeric: true),
                            DataColumn(label: Text('العملة')),
                            DataColumn(label: Text('الحساب')),
                            DataColumn(label: Text('البيان')),
                            DataColumn(label: Text('الصورة')),
                          ],
                          rows: state.confirmedTransfers.map((t) {
                            final company = loaded?.companies.where((c) => c.id == t.fromCompanyId).firstOrNull;
                            final account = loaded?.accounts.where((a) => a.id == t.accountId).firstOrNull;
                            final currency = loaded?.currencies.where((c) => c.id == t.currencyId).firstOrNull;
                            return DataRow(cells: [
                              DataCell(Text(DateFormatUtils.formatDate(t.dateTime), style: const TextStyle(fontSize: 12))),
                              DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                              DataCell(Text(NumberFormatUtils.formatAmount(t.amount), style: const TextStyle(fontSize: 12, color: AppColors.expenseRed, fontWeight: FontWeight.w600))),
                              DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                              DataCell(Text(account?.name ?? '—', style: const TextStyle(fontSize: 12))),
                              DataCell(SizedBox(width: 120, child: Text(t.description, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                              DataCell(ImageThumbnail(filePath: t.imageFilePath)),
                            ]);
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 20),
                    // Ziad cards
                    const Text('بطاقات زياد مرتجى', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    const SizedBox(height: 8),
                    if (state.ziadCards.isEmpty)
                      Padding(padding: const EdgeInsets.all(16), child: Text('لا توجد بطاقات', style: TextStyle(color: context.colors.textSecondary)))
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 12,
                          columns: const [
                            DataColumn(label: Text('التاريخ')),
                            DataColumn(label: Text('الشركة')),
                            DataColumn(label: Text('المبلغ'), numeric: true),
                            DataColumn(label: Text('العملة')),
                            DataColumn(label: Text('البيان')),
                            DataColumn(label: Text('صورة الفاتورة')),
                          ],
                          rows: state.ziadCards.map((c) {
                            final company = loaded?.companies.where((co) => co.id == c.companyId).firstOrNull;
                            final currency = loaded?.currencies.where((cu) => cu.id == c.currencyId).firstOrNull;
                            return DataRow(cells: [
                              DataCell(Text(DateFormatUtils.formatDate(c.date), style: const TextStyle(fontSize: 12))),
                              DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                              DataCell(Text(NumberFormatUtils.formatAmount(c.amount), style: const TextStyle(fontSize: 12, color: Colors.purple, fontWeight: FontWeight.w600))),
                              DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                              DataCell(SizedBox(width: 120, child: Text(c.description, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                              DataCell(ImageThumbnail(filePath: c.invoiceFilePath)),
                            ]);
                          }).toList(),
                        ),
                      ),
                    const SizedBox(height: 24),
                  ]),
                );
              },
            )),
          ]),
        );
      }),
    );
  }
}
