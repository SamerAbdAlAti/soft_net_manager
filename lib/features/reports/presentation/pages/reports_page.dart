import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../shared/widgets/period_filter_widget.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../cubit/reports_cubit.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late DateTime _from, _to;

  @override
  void initState() {
    super.initState();
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    _load();
  }

  void _load() => context.read<ReportsCubit>().load(from: _from, to: _to);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير'),
        actions: [
          BlocBuilder<ReportsCubit, ReportsState>(
            builder: (_, state) => state is ReportsLoaded
                ? TextButton.icon(
                    onPressed: () => _exportPdf(state.data),
                    icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                    label: const Text('تصدير PDF', style: TextStyle(color: Colors.white)),
                  )
                : const SizedBox(),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: PeriodFilterWidget(from: _from, to: _to,
            onFromChanged: (d) { setState(() => _from = d); _load(); },
            onToChanged: (d) { setState(() => _to = d); _load(); }),
        ),
        Expanded(child: BlocBuilder<ReportsCubit, ReportsState>(
          builder: (_, state) {
            if (state is ReportsLoading) return const Center(child: CircularProgressIndicator());
            if (state is ReportsError) return Center(child: Text('خطأ: ${state.message}'));
            if (state is! ReportsLoaded) return const SizedBox();
            return _buildContent(context, state.data);
          },
        )),
      ]),
    );
  }

  Widget _buildContent(BuildContext context, Map<String, dynamic> data) {
    final income = data['income'] as double;
    final txExp = data['txExpenses'] as double;
    final trExp = data['transferExpenses'] as double;
    final ziadExp = data['ziadExpenses'] as double;
    final totalExp = data['totalExpenses'] as double;
    final net = data['net'] as double;
    final companyData = data['companyData'] as List<Map<String, dynamic>>;
    final categoryData = data['categoryData'] as List<Map<String, dynamic>>;
    final fmt = NumberFormatUtils.formatAmount;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Summary
        Row(children: [
          Expanded(child: SummaryCard(title: 'الدخل الإجمالي', value: fmt(income), icon: Icons.trending_up, color: AppColors.incomeGreen)),
          const SizedBox(width: 12),
          Expanded(child: SummaryCard(title: 'مصروفات المعاملات', value: fmt(txExp), icon: Icons.receipt, color: AppColors.expenseRed)),
          const SizedBox(width: 12),
          Expanded(child: SummaryCard(title: 'مصروفات التحويلات', value: fmt(trExp), icon: Icons.send, color: AppColors.pendingOrange)),
          const SizedBox(width: 12),
          Expanded(child: SummaryCard(title: 'مصروفات زياد', value: fmt(ziadExp), icon: Icons.credit_card, color: Colors.purple)),
          const SizedBox(width: 12),
          Expanded(child: SummaryCard(title: 'إجمالي المصروفات', value: fmt(totalExp), icon: Icons.trending_down, color: AppColors.expenseRed)),
          const SizedBox(width: 12),
          Expanded(child: SummaryCard(title: 'الصافي', value: fmt(net), icon: Icons.account_balance_wallet,
            color: net >= 0 ? AppColors.incomeGreen : AppColors.expenseRed)),
        ]),
        const SizedBox(height: 20),
        // By company
        const Text('حسب الشركة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Table(
              columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1), 3: FlexColumnWidth(1)},
              children: [
                _tableHeader(context, ['الشركة', 'الدخل', 'المصروفات', 'الصافي']),
                ...companyData.map((c) => _tableRow(context, [
                  c['name'] as String,
                  fmt(c['income'] as double),
                  fmt(c['expenses'] as double),
                  fmt(c['net'] as double),
                ], netColor: (c['net'] as double) >= 0 ? AppColors.incomeGreen : AppColors.expenseRed)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        // By category
        const Text('حسب الفئة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Table(
              columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1)},
              children: [
                _tableHeader(context, ['الفئة', 'المبلغ', 'النسبة']),
                ...categoryData.map((c) => _tableRow(context, [
                  c['name'] as String,
                  fmt(c['amount'] as double),
                  '${(c['percentage'] as double).toStringAsFixed(1)}%',
                ])),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  TableRow _tableHeader(BuildContext context, List<String> labels) {
    return TableRow(
      decoration: BoxDecoration(color: context.colors.headerBg),
      children: labels.map((l) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(l, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
      )).toList(),
    );
  }

  TableRow _tableRow(BuildContext context, List<String> values, {Color? netColor}) {
    return TableRow(
      children: values.asMap().entries.map((e) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(e.value, style: TextStyle(
          fontSize: 13,
          color: (netColor != null && e.key == values.length - 1) ? netColor : context.colors.textPrimary,
          fontWeight: (netColor != null && e.key == values.length - 1) ? FontWeight.bold : FontWeight.normal,
        )),
      )).toList(),
    );
  }

  Future<void> _exportPdf(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    final income = data['income'] as double;
    final totalExp = data['totalExpenses'] as double;
    final net = data['net'] as double;
    final companyData = data['companyData'] as List<Map<String, dynamic>>;
    final fmt = NumberFormatUtils.formatAmount;

    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('تقرير مالي - شبكة سوفت',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('الفترة: ${DateFormatUtils.formatDate(_from)} - ${DateFormatUtils.formatDate(_to)}'),
          pw.SizedBox(height: 16),
          pw.Text('الدخل: ${fmt(income)}'),
          pw.Text('المصروفات: ${fmt(totalExp)}'),
          pw.Text('الصافي: ${fmt(net)}'),
          pw.SizedBox(height: 16),
          pw.Text('حسب الشركة:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ...companyData.map((c) => pw.Text(
            '${c['name']}: دخل ${fmt(c['income'] as double)} | مصروفات ${fmt(c['expenses'] as double)} | صافي ${fmt(c['net'] as double)}')),
        ],
      ),
    ));

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }
}
