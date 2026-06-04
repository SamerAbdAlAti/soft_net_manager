import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/state/date_range_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../features/transactions/domain/entities/transaction_entity.dart';
import '../../../../features/transfers/domain/entities/transfer_entity.dart';
import '../../../../features/ziad_cards/domain/entities/ziad_card_entity.dart';
import '../../../../shared/widgets/responsive_summary_row.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../cubit/reports_cubit.dart';

// ─── Arabic month names ───────────────────────────────────────────────────────
const _arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String _monthLabel(String key) {
  final p = key.split('-');
  return '${_arMonths[int.parse(p[1]) - 1]} ${p[0]}';
}

Color _netColor(double v) => v >= 0 ? AppColors.incomeGreen : AppColors.expenseRed;

// ─── Shared PDF preview dialog ────────────────────────────────────────────────

void _openPdfPreview(
  BuildContext context, {
  required String title,
  required String filename,
  required Future<Uint8List> Function() build,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dCtx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth:  MediaQuery.of(dCtx).size.width  * 0.88,
          maxHeight: MediaQuery.of(dCtx).size.height * 0.92,
        ),
        child: Column(children: [
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              const Icon(Icons.picture_as_pdf, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(dCtx),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ]),
          ),
          Expanded(
            child: PdfPreview(
              build: (fmt) => build(),
              allowSharing: true,
              allowPrinting: true,
              canChangePageFormat: false,
              canDebug: false,
              pdfFileName: filename,
            ),
          ),
        ]),
      ),
    ),
  );
}

// ─── PDF design tokens ────────────────────────────────────────────────────────

// Loaded once per PDF build — covers ₪ (U+20AA) and other chars Cairo lacks
pw.Font? _pdfFallbackFont;

Future<({pw.Font regular, pw.Font bold})> _loadFonts() async {
  final r = await PdfGoogleFonts.cairoRegular();
  final b = await PdfGoogleFonts.cairoBold();
  _pdfFallbackFont = await PdfGoogleFonts.notoSansRegular();
  return (regular: r, bold: b);
}

final _pdfBlue      = PdfColor.fromHex('1565C0');
final _pdfDarkBlue  = PdfColor.fromHex('0D47A1');
final _pdfGreen     = PdfColor.fromHex('2E7D32');
final _pdfRed       = PdfColor.fromHex('C62828');
final _pdfLightBlue = PdfColor.fromHex('E3F2FD');
final _pdfSilver    = PdfColor.fromHex('FAFAFA');

pw.TextStyle _ts(pw.Font regular, pw.Font bold, double size,
    {bool isBold = false, PdfColor? color}) =>
    pw.TextStyle(
      font: isBold ? bold : regular,
      fontSize: size,
      color: color,
      fontFallback: _pdfFallbackFont != null ? [_pdfFallbackFont!] : [],
    );

// ─── Shared header ────────────────────────────────────────────────────────────

String _pdfPeriod(DateTime from, DateTime to) =>
    'الفترة: ${DateFormatUtils.formatDate(from)} — ${DateFormatUtils.formatDate(to)}';

pw.Widget _pdfHeader(pw.Font r, pw.Font b, String title, DateTime from, DateTime to) =>
    pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [_pdfDarkBlue, _pdfBlue],
          begin: pw.Alignment.centerRight,
          end: pw.Alignment.centerLeft,
        ),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(title,
                style: _ts(r, b, 18, isBold: true, color: PdfColors.white),
                textDirection: pw.TextDirection.rtl),
            pw.SizedBox(height: 4),
            pw.Text(
              _pdfPeriod(from, to),
              style: _ts(r, b, 9.5, color: const PdfColor(1, 1, 1, 0.78)),
              textDirection: pw.TextDirection.rtl,
            ),
          ]),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: pw.BoxDecoration(
              color: const PdfColor(1, 1, 1, 0.15),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text('شبكة سوفت',
                style: _ts(r, b, 9, color: const PdfColor(1, 1, 1, 0.85)),
                textDirection: pw.TextDirection.rtl),
          ),
        ],
      ),
    );

// ─── Section divider ──────────────────────────────────────────────────────────

pw.Widget _pdfSection(pw.Font r, pw.Font b, String title) => pw.Container(
  margin: const pw.EdgeInsets.only(top: 18, bottom: 6),
  child: pw.Row(children: [
    pw.Container(width: 4, height: 22,
        decoration: pw.BoxDecoration(
          color: _pdfBlue,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
        )),
    pw.SizedBox(width: 8),
    pw.Text(title,
        style: _ts(r, b, 13, isBold: true, color: _pdfDarkBlue),
        textDirection: pw.TextDirection.rtl),
  ]),
);

// ─── Table ────────────────────────────────────────────────────────────────────

pw.Widget _pdfTable(pw.Font r, pw.Font b, List<String> headers,
    List<List<String>> rows, {List<List<String>>? totalsRows}) {
  pw.Widget cell(String text, {bool header = false, bool total = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: pw.Text(text,
            style: _ts(r, b, header ? 9.5 : (total ? 9.5 : 9),
                isBold: header || total,
                color: header
                    ? PdfColors.white
                    : (total ? _pdfDarkBlue : PdfColors.black)),
            textDirection: pw.TextDirection.rtl),
      );

  return pw.Table(
    border: pw.TableBorder.all(color: const PdfColor(0.85, 0.85, 0.85), width: 0.4),
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(
            colors: [_pdfDarkBlue, _pdfBlue],
            begin: pw.Alignment.centerRight,
            end: pw.Alignment.centerLeft,
          ),
        ),
        children: headers.map((h) => cell(h, header: true)).toList(),
      ),
      ...rows.asMap().entries.map((e) => pw.TableRow(
        decoration: pw.BoxDecoration(
          color: e.key.isEven ? _pdfSilver : PdfColors.white,
        ),
        children: e.value.map((v) => cell(v)).toList(),
      )),
      if (totalsRows != null)
        ...totalsRows.map((row) => pw.TableRow(
          decoration: pw.BoxDecoration(color: _pdfLightBlue),
          children: row.map((v) => cell(v, total: true)).toList(),
        )),
    ],
  );
}

// ─── Page footer ──────────────────────────────────────────────────────────────

pw.Widget _pdfPageFooter(pw.Font r, pw.Font b, pw.Context ctx) =>
    pw.Container(
      padding: const pw.EdgeInsets.only(top: 5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('شبكة سوفت - إدارة مالية',
              style: _ts(r, b, 7.5, color: PdfColors.grey600),
              textDirection: pw.TextDirection.rtl),
          pw.Text('صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
              style: _ts(r, b, 7.5, color: PdfColors.grey600)),
        ],
      ),
    );

// ─── Cover page (for comprehensive PDF) ──────────────────────────────────────

pw.Page _pdfCoverPage(pw.Font r, pw.Font b, DateTime from, DateTime to) =>
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Container(
        color: _pdfDarkBlue,
        padding: const pw.EdgeInsets.symmetric(horizontal: 56, vertical: 64),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Top bar
            pw.Container(
              height: 4, color: PdfColors.white,
              margin: const pw.EdgeInsets.only(bottom: 40),
            ),
            // App brand
            pw.Text('شبكة سوفت - إدارة مالية',
                style: _ts(r, b, 12, color: const PdfColor(1, 1, 1, 0.6)),
                textDirection: pw.TextDirection.rtl),
            pw.SizedBox(height: 24),
            // Report title
            pw.Text('التقرير المالي الشامل',
                style: _ts(r, b, 36, isBold: true, color: PdfColors.white),
                textDirection: pw.TextDirection.rtl),
            pw.SizedBox(height: 12),
            // Subtitle line
            pw.Container(width: 80, height: 3, color: _pdfGreen),
            pw.SizedBox(height: 28),
            // Period chip
            pw.Container(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: pw.BoxDecoration(
                color: const PdfColor(1, 1, 1, 0.12),
                borderRadius:
                    const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(
                    color: const PdfColor(1, 1, 1, 0.25), width: 0.5),
              ),
              child: pw.Text(
                _pdfPeriod(from, to),
                style: _ts(r, b, 14, color: PdfColors.white),
                textDirection: pw.TextDirection.rtl,
              ),
            ),
            pw.Spacer(),
            // Bottom info
            pw.Divider(color: const PdfColor(1, 1, 1, 0.2)),
            pw.SizedBox(height: 10),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                    'تاريخ الإنشاء: ${DateFormatUtils.formatDate(DateTime.now())}',
                    style: _ts(r, b, 9,
                        color: const PdfColor(1, 1, 1, 0.55)),
                    textDirection: pw.TextDirection.rtl),
                pw.Text('تقرير سري - للاستخدام الداخلي',
                    style: _ts(r, b, 9,
                        color: const PdfColor(1, 1, 1, 0.45)),
                    textDirection: pw.TextDirection.rtl),
              ],
            ),
          ],
        ),
      ),
    );

// ─── Financial summary table (for comprehensive PDF) ─────────────────────────

pw.Widget _pdfFinancialSummary(pw.Font r, pw.Font b,
    String Function(double) fmt, double income, double trIncome,
    double txExp, double zExp, double totalExp, double net) {
  pw.TableRow summaryRow(String label, String value, PdfColor color,
      {bool bold = false, bool shaded = false}) =>
      pw.TableRow(
        decoration: shaded
            ? pw.BoxDecoration(color: _pdfLightBlue)
            : const pw.BoxDecoration(),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: pw.Text(label,
                style: _ts(r, b, 10.5, isBold: bold),
                textDirection: pw.TextDirection.rtl),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: pw.Text(value,
                style: _ts(r, b, 10.5, isBold: true, color: color),
                textDirection: pw.TextDirection.rtl),
          ),
        ],
      );

  return pw.Table(
    border: pw.TableBorder.all(
        color: const PdfColor(0.85, 0.85, 0.85), width: 0.4),
    columnWidths: {
      0: const pw.FlexColumnWidth(3),
      1: const pw.FlexColumnWidth(2),
    },
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(
            colors: [_pdfDarkBlue, _pdfBlue],
            begin: pw.Alignment.centerRight,
            end: pw.Alignment.centerLeft,
          ),
        ),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: pw.Text('البيان',
                style: _ts(r, b, 10.5, isBold: true, color: PdfColors.white),
                textDirection: pw.TextDirection.rtl),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: pw.Text('المبلغ',
                style: _ts(r, b, 10.5, isBold: true, color: PdfColors.white),
                textDirection: pw.TextDirection.rtl),
          ),
        ],
      ),
      summaryRow('إجمالي الدخل', fmt(income), _pdfGreen, bold: true),
      summaryRow('    منها: إيرادات الحوالات المؤكدة', fmt(trIncome), _pdfGreen),
      summaryRow('مصروفات المعاملات', fmt(txExp), _pdfRed),
      summaryRow('مصروفات فواتير البطاقات', fmt(zExp), _pdfRed),
      summaryRow('إجمالي المصروفات', fmt(totalExp), _pdfRed, bold: true),
      summaryRow(
          'الصافي القابل للتوزيع',
          fmt(net),
          net >= 0 ? _pdfGreen : _pdfRed,
          bold: true,
          shaded: true),
    ],
  );
}

// ─── Comprehensive PDF builder ────────────────────────────────────────────────

Future<Uint8List> _buildComprehensivePdf(
    Map<String, dynamic> data, DateTime from, DateTime to) async {
  final fonts = await _loadFonts();
  final r = fonts.regular;
  final b = fonts.bold;
  final fmt = NumberFormatUtils.formatAmount;

  // Data extraction
  final companyData  = data['companyData']  as List<Map<String, dynamic>>;
  final accountData  = data['accountData']  as List<Map<String, dynamic>>;
  final categoryData = data['categoryData'] as List<Map<String, dynamic>>;
  final monthlyData  = data['monthlyData']  as List<Map<String, dynamic>>;
  final txList   = data['transactions'] as List<TransactionEntity>;
  final trList   = data['transfers']    as List<TransferEntity>;
  final zList    = data['ziadCards']    as List<ZiadCardEntity>;
  final companies  = data['companies']  as List;
  final categories = data['categories'] as List;
  final currencies = data['currencies'] as List;

  final income   = (data['income']        as double?) ?? 0.0;
  final trIncome = (data['transferIncome'] as double?) ?? 0.0;
  final txExp    = (data['txExpenses']    as double?) ?? 0.0;
  final zExp     = (data['ziadExpenses']  as double?) ?? 0.0;
  final totalExp = (data['totalExpenses'] as double?) ?? 0.0;
  final net      = (data['net']           as double?) ?? 0.0;

  String cName(int id)   => (companies .where((c) => c.id == id).firstOrNull?.name ?? '—') as String;
  String catName(int id) => (categories.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;
  String sym(int id)     => (currencies.where((c) => c.id == id).firstOrNull?.symbol ?? '') as String;

  final pdf = pw.Document();

  // ── Cover page ──────────────────────────────────────────────────────────────
  pdf.addPage(_pdfCoverPage(r, b, from, to));

  // ── All sections (auto-paginated) ───────────────────────────────────────────
  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 36),
    textDirection: pw.TextDirection.rtl,
    footer: (ctx) => _pdfPageFooter(r, b, ctx),
    build: (_) => [
      _pdfHeader(r, b, 'التقرير المالي الشامل', from, to),

      // ── 1. Financial Summary ────────────────────────────────────────────────
      _pdfSection(r, b, '١ · الملخص المالي'),
      pw.SizedBox(height: 6),
      _pdfFinancialSummary(r, b, fmt, income, trIncome, txExp, zExp, totalExp, net),

      // ── 2. Companies ───────────────────────────────────────────────────────
      _pdfSection(r, b, '٢ · التفصيل حسب الشركة'),
      pw.SizedBox(height: 6),
      if (companyData.isEmpty)
        pw.Text('لا توجد بيانات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else
        _pdfTable(r, b,
          ['الشركة', 'الدخل', 'المصروفات', 'الصافي'],
          companyData.map((c) => [
            c['name'] as String,
            fmt(c['income']   as double),
            fmt(c['expenses'] as double),
            '${(c['net'] as double) >= 0 ? '+' : ''}${fmt(c['net'] as double)}',
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(companyData.fold(0.0, (s, c) => s + (c['income']   as double))),
            fmt(companyData.fold(0.0, (s, c) => s + (c['expenses'] as double))),
            '${net >= 0 ? '+' : ''}${fmt(companyData.fold(0.0, (s, c) => s + (c['net'] as double)))}',
          ]],
        ),

      // ── 3. Accounts ────────────────────────────────────────────────────────
      _pdfSection(r, b, '٣ · التفصيل حسب الحساب'),
      pw.SizedBox(height: 6),
      if (accountData.isEmpty)
        pw.Text('لا توجد بيانات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else
        _pdfTable(r, b,
          ['الحساب', 'الدخل', 'المصروفات', 'الصافي'],
          accountData.map((a) => [
            a['name'] as String,
            fmt(a['income']   as double),
            fmt(a['expenses'] as double),
            '${(a['net'] as double) >= 0 ? '+' : ''}${fmt(a['net'] as double)}',
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(accountData.fold(0.0, (s, a) => s + (a['income']   as double))),
            fmt(accountData.fold(0.0, (s, a) => s + (a['expenses'] as double))),
            '${net >= 0 ? '+' : ''}${fmt(accountData.fold(0.0, (s, a) => s + (a['net'] as double)))}',
          ]],
        ),

      // ── 4. Categories ──────────────────────────────────────────────────────
      _pdfSection(r, b, '٤ · المصروفات حسب الفئة'),
      pw.SizedBox(height: 6),
      if (categoryData.isEmpty)
        pw.Text('لا توجد بيانات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else
        _pdfTable(r, b,
          ['الفئة', 'المبلغ', 'النسبة %'],
          categoryData.map((c) => [
            c['name'] as String,
            fmt(c['amount'] as double),
            '${(c['percentage'] as double).toStringAsFixed(1)}%',
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(categoryData.fold(0.0, (s, c) => s + (c['amount'] as double))),
            '100%',
          ]],
        ),

      // ── 5. Monthly ─────────────────────────────────────────────────────────
      _pdfSection(r, b, '٥ · التحليل الشهري'),
      pw.SizedBox(height: 6),
      if (monthlyData.isEmpty)
        pw.Text('لا توجد بيانات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else
        _pdfTable(r, b,
          ['الشهر', 'الدخل', 'حوالات', 'مصر.معاملات', 'فواتير', 'الصافي'],
          monthlyData.map((m) => [
            _monthLabel(m['month'] as String),
            fmt(m['income']       as double),
            fmt(m['trIncome']     as double),
            fmt(m['txExpenses']   as double),
            fmt(m['ziadExpenses'] as double),
            '${(m['net'] as double) >= 0 ? '+' : ''}${fmt(m['net'] as double)}',
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(monthlyData.fold(0.0, (s, m) => s + (m['income']       as double))),
            fmt(monthlyData.fold(0.0, (s, m) => s + (m['trIncome']     as double))),
            fmt(monthlyData.fold(0.0, (s, m) => s + (m['txExpenses']   as double))),
            fmt(monthlyData.fold(0.0, (s, m) => s + (m['ziadExpenses'] as double))),
            '${net >= 0 ? '+' : ''}${fmt(monthlyData.fold(0.0, (s, m) => s + (m['net'] as double)))}',
          ]],
        ),

      // ── 6. Transactions ────────────────────────────────────────────────────
      _pdfSection(r, b, '٦ · المعاملات التفصيلية (${txList.length} سجل)'),
      pw.SizedBox(height: 6),
      if (txList.isEmpty)
        pw.Text('لا توجد معاملات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else ...[
        _pdfTable(r, b,
          ['التاريخ', 'النوع', 'الشركة', 'البيان', 'الفئة', 'المبلغ'],
          txList.take(5000).map((t) => [
            DateFormatUtils.formatDate(t.date),
            t.type,
            cName(t.companyId),
            t.description,
            catName(t.categoryId),
            '${fmt(t.amount)} ${sym(t.currencyId)}',
          ]).toList(),
          totalsRows: [[
            '${txList.length} سجل', '', '', '',
            fmt(txList.where((t) => t.type == 'دخل').fold(0.0, (s, t) => s + t.amount)),
            fmt(txList.where((t) => t.type != 'دخل').fold(0.0, (s, t) => s + t.amount)),
          ]],
        ),
        if (txList.length > 5000)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text('* يُعرض أول 300 سجل فقط من أصل ${txList.length}',
                style: _ts(r, b, 8, color: PdfColors.grey600),
                textDirection: pw.TextDirection.rtl),
          ),
      ],

      // ── 7. Transfers ───────────────────────────────────────────────────────
      _pdfSection(r, b, '٧ · التحويلات (${trList.length} تحويل)'),
      pw.SizedBox(height: 6),
      if (trList.isEmpty)
        pw.Text('لا توجد تحويلات', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else ...[
        _pdfTable(r, b,
          ['التاريخ', 'الشركة', 'المبلغ', 'البيان', 'الحالة'],
          trList.take(5000).map((t) => [
            DateFormatUtils.formatDate(t.dateTime),
            cName(t.fromCompanyId),
            '${fmt(t.amount)} ${sym(t.currencyId)}',
            t.description,
            t.status,
          ]).toList(),
          totalsRows: [[
            '${trList.length} تحويل', '',
            fmt(trList.fold(0.0, (s, t) => s + t.amount)),
            '',
            '${trList.where((t) => t.isConfirmed).length} مؤكد',
          ]],
        ),
        if (trList.length > 5000)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text('* يُعرض أول 300 سجل فقط من أصل ${trList.length}',
                style: _ts(r, b, 8, color: PdfColors.grey600),
                textDirection: pw.TextDirection.rtl),
          ),
      ],

      // ── 8. Ziad Cards ──────────────────────────────────────────────────────
      _pdfSection(r, b, '٨ · فواتير البطاقات (${zList.length} بطاقة)'),
      pw.SizedBox(height: 6),
      if (zList.isEmpty)
        pw.Text('لا توجد فواتير', style: _ts(r, b, 10, color: PdfColors.grey600),
            textDirection: pw.TextDirection.rtl)
      else ...[
        _pdfTable(r, b,
          ['التاريخ', 'الشركة', 'المبلغ', 'البيان', 'ملاحظة'],
          zList.take(5000).map((z) => [
            DateFormatUtils.formatDate(z.date),
            cName(z.companyId),
            '${fmt(z.amount)} ${sym(z.currencyId)}',
            z.description,
            z.note,
          ]).toList(),
          totalsRows: [[
            '${zList.length} بطاقة', '',
            fmt(zList.fold(0.0, (s, z) => s + z.amount)),
            '', '',
          ]],
        ),
        if (zList.length > 5000)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text('* يُعرض أول 300 سجل فقط من أصل ${zList.length}',
                style: _ts(r, b, 8, color: PdfColors.grey600),
                textDirection: pw.TextDirection.rtl),
          ),
      ],
    ],
  ));

  return Uint8List.fromList(await pdf.save());
}

// ─── Client-side filter helpers ──────────────────────────────────────────────

List<TransactionEntity> _filteredTx(Map<String, dynamic> d, int? cId, int? aId) =>
    (d['transactions'] as List<TransactionEntity>)
        .where((t) => (cId == null || t.companyId == cId) && (aId == null || t.accountId == aId))
        .toList();

List<TransferEntity> _filteredTr(Map<String, dynamic> d, int? cId, int? aId) =>
    (d['transfers'] as List<TransferEntity>)
        .where((t) => (cId == null || t.fromCompanyId == cId) && (aId == null || t.accountId == aId))
        .toList();

List<ZiadCardEntity> _filteredZiad(Map<String, dynamic> d, int? cId, int? aId) =>
    (d['ziadCards'] as List<ZiadCardEntity>)
        .where((z) => (cId == null || z.companyId == cId) && (aId == null || z.accountId == aId))
        .toList();

Map<String, double> _filteredAgg(Map<String, dynamic> d, int? cId, int? aId) {
  final tx   = _filteredTx(d, cId, aId);
  final tr   = _filteredTr(d, cId, aId);
  final z    = _filteredZiad(d, cId, aId);
  final txI  = tx.where((t) => t.type == 'دخل').fold(0.0, (s, t) => s + t.amount);
  final trI  = tr.where((t) => t.isConfirmed).fold(0.0, (s, t) => s + t.amount);
  final txE  = tx.where((t) => t.type != 'دخل').fold(0.0, (s, t) => s + t.amount);
  final zE   = z.fold(0.0, (s, v) => s + v.amount);
  final totalInc = txI + trI;
  return {
    'income':         totalInc,
    'txIncome':       txI,
    'transferIncome': trI,
    'txExpenses':     txE,
    'ziadExpenses':   zE,
    'totalExpenses':  txE + zE,
    'net':            totalInc - txE - zE,
  };
}

List<Map<String, dynamic>> _filteredCategories(Map<String, dynamic> d, int? cId, int? aId) {
  final expenses = _filteredTx(d, cId, aId).where((t) => t.type != 'دخل').toList();
  final cats = d['categories'] as List;
  final totals = <int, double>{};
  for (final t in expenses) { totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amount; }
  final total = expenses.fold(0.0, (s, t) => s + t.amount);
  final result = totals.entries.map((e) {
    final cat = cats.where((c) => c.id == e.key).firstOrNull;
    return {'name': (cat?.name ?? 'غير مصنف') as String, 'amount': e.value,
            'percentage': total > 0 ? (e.value / total * 100) : 0.0};
  }).toList()..sort((a, b) => (b['amount'] as double).compareTo(a['amount'] as double));
  return result;
}

List<Map<String, dynamic>> _filteredMonthly(Map<String, dynamic> d, int? cId, int? aId) {
  final tx = _filteredTx(d, cId, aId);
  final tr = _filteredTr(d, cId, aId);
  final z  = _filteredZiad(d, cId, aId);
  final m = <String, Map<String, double>>{};
  void add(String k, String f, double v) {
    m.putIfAbsent(k, () => {'income': 0, 'txIncome': 0, 'trIncome': 0, 'txExpenses': 0, 'ziadExpenses': 0});
    m[k]![f] = m[k]![f]! + v;
  }
  for (final t in tx) {
    final k = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
    if (t.type == 'دخل') {
      add(k, 'txIncome', t.amount);
      add(k, 'income', t.amount);
    } else {
      add(k, 'txExpenses', t.amount);
    }
  }
  for (final t in tr) {
    if (t.isConfirmed) {
      final k = '${t.dateTime.year}-${t.dateTime.month.toString().padLeft(2, '0')}';
      add(k, 'trIncome', t.amount);
      add(k, 'income', t.amount);
    }
  }
  for (final z2 in z) {
    add('${z2.date.year}-${z2.date.month.toString().padLeft(2, '0')}', 'ziadExpenses', z2.amount);
  }
  return (m.entries.map((e) {
    final inc = e.value['income']!;
    final exp = e.value['txExpenses']! + e.value['ziadExpenses']!;
    return {
      'month':        e.key,
      'income':       inc,
      'txIncome':     e.value['txIncome']!,
      'trIncome':     e.value['trIncome']!,
      'txExpenses':   e.value['txExpenses']!,
      'ziadExpenses': e.value['ziadExpenses']!,
      'expenses':     exp,
      'net':          inc - exp,
    };
  }).toList()..sort((a, b) => (a['month'] as String).compareTo(b['month'] as String)));
}

String _nameById(List list, int? id) =>
    id == null ? '' : (list.where((e) => e.id == id).firstOrNull?.name ?? '') as String;

// ─── Page ─────────────────────────────────────────────────────────────────────

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage>
    with SingleTickerProviderStateMixin {
  late DateTime _from, _to;
  late TabController _tab;
  int? _filterCompanyId;
  int? _filterAccountId;

  static const _tabs = [
    (icon: Icons.dashboard_outlined,       label: 'الملخص'),
    (icon: Icons.business_outlined,        label: 'الشركات'),
    (icon: Icons.account_balance_outlined, label: 'الحسابات'),
    (icon: Icons.category_outlined,        label: 'الفئات'),
    (icon: Icons.calendar_month_outlined,  label: 'الشهري'),
    (icon: Icons.list_alt_outlined,        label: 'التفصيلي'),
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    final range = context.read<DateRangeCubit>().state;
    _from = range.from;
    _to   = range.to;
    _load();
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  void _load() => context.read<ReportsCubit>().load(from: _from, to: _to);

  void _openComprehensivePdf(BuildContext context) {
    final state = context.read<ReportsCubit>().state;
    if (state is! ReportsLoaded) return;
    _openPdfPreview(
      context,
      title: 'التقرير المالي الشامل',
      filename: 'تقرير_شامل_${_from.year}-${_from.month.toString().padLeft(2,'0')}-${_from.day.toString().padLeft(2,'0')}.pdf',
      build: () => _buildComprehensivePdf(state.data, _from, _to),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DateRangeCubit, DateRangeState>(
      listenWhen: (p, c) => c.from != _from || c.to != _to,
      listener: (_, s) { setState(() { _from = s.from; _to = s.to; }); _load(); },
      child: Scaffold(
        appBar: AppBar(
          title: Row(children: [
            const Text('التقارير'),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calendar_today, size: 13, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  DateFormatUtils.formatDate(_from),
                  style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5),
                  child: Icon(Icons.arrow_back, size: 12, color: Colors.white70),
                ),
                Text(
                  DateFormatUtils.formatDate(_to),
                  style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
          ]),
          actions: [
            BlocBuilder<ReportsCubit, ReportsState>(
              builder: (ctx, state) => Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: state is ReportsLoaded
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.06),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf, size: 15),
                    label: const Text('تقرير شامل', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    onPressed: state is ReportsLoaded ? () => _openComprehensivePdf(ctx) : null,
                  ),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            controller: _tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            unselectedLabelStyle: const TextStyle(fontSize: 11),
            tabs: _tabs.map((t) => Tab(icon: Icon(t.icon, size: 18), text: t.label)).toList(),
          ),
        ),
        body: BlocBuilder<ReportsCubit, ReportsState>(
          builder: (_, state) {
            if (state is ReportsLoading) return const Center(child: CircularProgressIndicator());
            if (state is ReportsError)   return Center(child: Text('خطأ: ${state.message}'));
            if (state is! ReportsLoaded) return const SizedBox();
            final d = state.data;
            final cId = _filterCompanyId;
            final aId = _filterAccountId;
            return Column(children: [
              _FilterBar(
                companies: d['companies'] as List,
                accounts:  d['accounts']  as List,
                companyId: cId,
                accountId: aId,
                onCompanyChanged: (v) => setState(() => _filterCompanyId = v),
                onAccountChanged: (v) => setState(() => _filterAccountId = v),
                onClear: () => setState(() { _filterCompanyId = null; _filterAccountId = null; }),
              ),
              Expanded(child: TabBarView(
                controller: _tab,
                children: [
                  _SummaryTab( data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                  _CompanyTab( data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                  _AccountTab( data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                  _CategoryTab(data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                  _MonthlyTab( data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                  _DetailedTab(data: d, from: _from, to: _to, companyId: cId, accountId: aId),
                ],
              )),
            ]);
          },
        ),
      ),
    );
  }
}

// ─── Shared tab toolbar (title + PDF button) ─────────────────────────────────

class _TabBar2 extends StatelessWidget {
  final String title;
  final IconData icon;
  final String pdfTitle;
  final String pdfFilename;
  final Future<Uint8List> Function() buildPdf;

  const _TabBar2({
    required this.title,
    required this.icon,
    required this.pdfTitle,
    required this.pdfFilename,
    required this.buildPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.headerBg,
        border: Border(bottom: BorderSide(color: context.colors.divider)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
        const Spacer(),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: OutlinedButton.icon(
            onPressed: () => _openPdfPreview(
              context,
              title: pdfTitle,
              filename: pdfFilename,
              build: buildPdf,
            ),
            icon: const Icon(Icons.picture_as_pdf, size: 16),
            label: const Text('تصدير PDF', style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      ]),
    );
  }
}

// ─── Shared report table widget ───────────────────────────────────────────────

class _ReportTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final List<String>? totalsRow;
  final List<double>? flexes;
  final List<TextAlign>? aligns;

  const _ReportTable({
    required this.headers,
    required this.rows,
    this.totalsRow,
    this.flexes,
    this.aligns,
  });

  @override
  Widget build(BuildContext context) {
    final cols = headers.length;
    final fl = flexes ?? List.filled(cols, 1.0);
    final al = aligns ?? List.filled(cols, TextAlign.start);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          color: context.colors.headerBg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: List.generate(cols, (i) => Expanded(
            flex: (fl[i] * 10).round(),
            child: Text(headers[i], textAlign: al[i],
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
          ))),
        ),
        ...rows.asMap().entries.map((e) => Container(
          decoration: BoxDecoration(
            color: e.key.isEven ? context.colors.card.withValues(alpha: 0.3) : null,
            border: Border(bottom: BorderSide(color: context.colors.divider, width: 0.5)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(children: List.generate(cols, (i) => Expanded(
            flex: (fl[i] * 10).round(),
            child: Text(e.value[i], textAlign: al[i], style: const TextStyle(fontSize: 12)),
          ))),
        )),
        if (totalsRow != null)
          Container(
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              border: Border(top: BorderSide(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: List.generate(cols, (i) => Expanded(
              flex: (fl[i] * 10).round(),
              child: Text(totalsRow![i], textAlign: al[i],
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
            ))),
          ),
      ]),
    );
  }
}

// ─── Tab 1: Summary ───────────────────────────────────────────────────────────

class _SummaryTab extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _SummaryTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final agg = (companyId != null || accountId != null)
        ? _filteredAgg(data, companyId, accountId)
        : <String, double>{
            'income': data['income'] as double,
            'txExpenses': data['txExpenses'] as double,
            'transferExpenses': data['transferExpenses'] as double,
            'ziadExpenses': data['ziadExpenses'] as double,
            'totalExpenses': data['totalExpenses'] as double,
            'net': data['net'] as double,
          };
    final income   = agg['income']!;
    final trInc    = agg['transferIncome']!;
    final txExp    = agg['txExpenses']!;
    final ziadExp  = agg['ziadExpenses']!;
    final totalExp = agg['totalExpenses']!;
    final net      = agg['net']!;

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _pdfHeader(r, b, 'تقرير الملخص المالي', from, to),
        pw.SizedBox(height: 16),
        _pdfSection(r, b, 'الملخص المالي'),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            _pdfSummaryRow(r, b, 'الدخل الإجمالي', fmt(income), _pdfGreen),
            _pdfSummaryRow(r, b, 'منها إيرادات الحوالات المؤكدة', fmt(trInc), _pdfGreen),
            _pdfSummaryRow(r, b, 'مصروفات المعاملات', fmt(txExp), _pdfRed),
            _pdfSummaryRow(r, b, 'مصروفات فواتير البطاقات', fmt(ziadExp), _pdfRed),
            _pdfSummaryRow(r, b, 'إجمالي المصروفات', fmt(totalExp), _pdfRed, isBold: true),
            _pdfSummaryRow(r, b, 'الصافي', fmt(net), net >= 0 ? _pdfGreen : _pdfRed, isBold: true),
          ],
        ),
      ]),
    ));
    return Uint8List.fromList(await pdf.save());
  }

  pw.TableRow _pdfSummaryRow(pw.Font r, pw.Font b, String label, String val, PdfColor color, {bool isBold = false}) =>
      pw.TableRow(children: [
        pw.Padding(padding: const pw.EdgeInsets.all(8),
            child: pw.Text(label, style: _ts(r, b, 11, isBold: isBold), textDirection: pw.TextDirection.rtl)),
        pw.Padding(padding: const pw.EdgeInsets.all(8),
            child: pw.Text(val, style: _ts(r, b, 11, isBold: true, color: color), textDirection: pw.TextDirection.rtl)),
      ]);

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final agg      = (companyId != null || accountId != null)
        ? _filteredAgg(data, companyId, accountId)
        : <String, double>{
            'income':         data['income']         as double,
            'transferIncome': data['transferIncome']  as double,
            'txExpenses':     data['txExpenses']      as double,
            'ziadExpenses':   data['ziadExpenses']    as double,
            'totalExpenses':  data['totalExpenses']   as double,
            'net':            data['net']             as double,
          };
    final income   = agg['income']!;
    final trInc    = agg['transferIncome']!;
    final txExp    = agg['txExpenses']!;
    final ziadExp  = agg['ziadExpenses']!;
    final totalExp = agg['totalExpenses']!;
    final net      = agg['net']!;

    return Column(children: [
      _TabBar2(
        title: 'الملخص المالي', icon: Icons.dashboard_outlined,
        pdfTitle: 'تقرير الملخص المالي',
        pdfFilename: 'ملخص_مالي.pdf',
        buildPdf: _buildPdf,
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ResponsiveSummaryRow(cards: [
              SummaryCard(title: 'الدخل الإجمالي', value: fmt(income),
                  icon: Icons.trending_up, color: AppColors.incomeGreen),
              SummaryCard(title: 'إيرادات الحوالات المؤكدة', value: fmt(trInc),
                  icon: Icons.send, color: Colors.teal),
              SummaryCard(title: 'مصروفات المعاملات', value: fmt(txExp),
                  icon: Icons.receipt_long, color: AppColors.expenseRed),
              SummaryCard(title: 'مصروفات فواتير البطاقات', value: fmt(ziadExp),
                  icon: Icons.credit_card, color: Colors.purple),
              SummaryCard(title: 'إجمالي المصروفات', value: fmt(totalExp),
                  icon: Icons.trending_down, color: AppColors.expenseRed),
              SummaryCard(title: 'الصافي', value: fmt(net),
                  icon: Icons.account_balance_wallet, color: _netColor(net)),
            ]),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Icon(Icons.pie_chart_outline, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text('نسبة الدخل مقابل المصروفات',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ]),
                  const SizedBox(height: 14),
                  _RatioBar(income: income, expenses: totalExp),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _LegendDot(color: AppColors.incomeGreen, label:
                        'دخل  ${income + totalExp > 0 ? (income / (income + totalExp) * 100).toStringAsFixed(1) : 0}%'),
                    _LegendDot(color: AppColors.expenseRed, label:
                        'مصروفات  ${income + totalExp > 0 ? (totalExp / (income + totalExp) * 100).toStringAsFixed(1) : 0}%'),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _RatioBar extends StatelessWidget {
  final double income, expenses;
  const _RatioBar({required this.income, required this.expenses});
  @override
  Widget build(BuildContext context) {
    final total = income + expenses;
    final iPct  = total > 0 ? income / total : 0.5;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(height: 22, child: Row(children: [
        Expanded(flex: (iPct * 100).round().clamp(1, 99),
            child: Container(color: AppColors.incomeGreen)),
        Expanded(flex: ((1 - iPct) * 100).round().clamp(1, 99),
            child: Container(color: AppColors.expenseRed)),
      ])),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color; final String label;
  const _LegendDot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 6),
    Text(label, style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
  ]);
}

// ─── Tab 2: Companies ─────────────────────────────────────────────────────────

class _CompanyTab extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _CompanyTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  List<Map<String, dynamic>> get _rows {
    final all = data['companyData'] as List<Map<String, dynamic>>;
    if (companyId == null) return all;
    final name = _nameById(data['companies'] as List, companyId);
    return all.where((r) => r['name'] == name).toList();
  }

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _pdfHeader(r, b, 'تقرير حسب الشركة', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'التفصيل حسب الشركة'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['الشركة', 'الدخل', 'المصروفات', 'الصافي'],
          rows.map((c) => [
            c['name'] as String, fmt(c['income'] as double),
            fmt(c['expenses'] as double), fmt(c['net'] as double),
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(rows.fold(0.0, (s, c) => s + (c['income'] as double))),
            fmt(rows.fold(0.0, (s, c) => s + (c['expenses'] as double))),
            fmt(rows.fold(0.0, (s, c) => s + (c['net'] as double))),
          ]],
        ),
      ]),
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final totI = rows.fold(0.0, (s, r) => s + (r['income'] as double));
    final totE = rows.fold(0.0, (s, r) => s + (r['expenses'] as double));
    final totN = rows.fold(0.0, (s, r) => s + (r['net'] as double));

    return Column(children: [
      _TabBar2(
        title: 'التقرير حسب الشركة', icon: Icons.business_outlined,
        pdfTitle: 'تقرير حسب الشركة', pdfFilename: 'تقرير_الشركات.pdf',
        buildPdf: _buildPdf,
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['الشركة', 'الدخل', 'المصروفات', 'الصافي'],
          flexes: const [2, 1, 1, 1],
          aligns: const [TextAlign.start, TextAlign.end, TextAlign.end, TextAlign.end],
          rows: rows.map((r) => [
            r['name'] as String, fmt(r['income'] as double),
            fmt(r['expenses'] as double),
            '${(r['net'] as double) >= 0 ? '+' : ''}${fmt(r['net'] as double)}',
          ]).toList(),
          totalsRow: ['الإجمالي', fmt(totI), fmt(totE),
            '${totN >= 0 ? '+' : ''}${fmt(totN)}'],
        ),
      )),
    ]);
  }
}

// ─── Tab 3: Accounts ─────────────────────────────────────────────────────────

class _AccountTab extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _AccountTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  List<Map<String, dynamic>> get _rows {
    final all = data['accountData'] as List<Map<String, dynamic>>;
    if (accountId == null) return all;
    final name = _nameById(data['accounts'] as List, accountId);
    return all.where((r) => r['name'] == name).toList();
  }

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _pdfHeader(r, b, 'تقرير حسب الحساب', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'التفصيل حسب الحساب'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['الحساب', 'الدخل', 'المصروفات', 'الصافي'],
          rows.map((a) => [
            a['name'] as String, fmt(a['income'] as double),
            fmt(a['expenses'] as double), fmt(a['net'] as double),
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(rows.fold(0.0, (s, a) => s + (a['income'] as double))),
            fmt(rows.fold(0.0, (s, a) => s + (a['expenses'] as double))),
            fmt(rows.fold(0.0, (s, a) => s + (a['net'] as double))),
          ]],
        ),
      ]),
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final totI = rows.fold(0.0, (s, r) => s + (r['income'] as double));
    final totE = rows.fold(0.0, (s, r) => s + (r['expenses'] as double));
    final totN = rows.fold(0.0, (s, r) => s + (r['net'] as double));

    return Column(children: [
      _TabBar2(
        title: 'التقرير حسب الحساب', icon: Icons.account_balance_outlined,
        pdfTitle: 'تقرير حسب الحساب', pdfFilename: 'تقرير_الحسابات.pdf',
        buildPdf: _buildPdf,
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['الحساب', 'الدخل', 'المصروفات', 'الصافي'],
          flexes: const [2, 1, 1, 1],
          aligns: const [TextAlign.start, TextAlign.end, TextAlign.end, TextAlign.end],
          rows: rows.map((r) => [
            r['name'] as String, fmt(r['income'] as double),
            fmt(r['expenses'] as double),
            '${(r['net'] as double) >= 0 ? '+' : ''}${fmt(r['net'] as double)}',
          ]).toList(),
          totalsRow: ['الإجمالي', fmt(totI), fmt(totE),
            '${totN >= 0 ? '+' : ''}${fmt(totN)}'],
        ),
      )),
    ]);
  }
}

// ─── Tab 4: Categories ───────────────────────────────────────────────────────

class _CategoryTab extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _CategoryTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  List<Map<String, dynamic>> get _rows =>
      (companyId == null && accountId == null)
          ? data['categoryData'] as List<Map<String, dynamic>>
          : _filteredCategories(data, companyId, accountId);

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final total = rows.fold(0.0, (s, c) => s + (c['amount'] as double));
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        _pdfHeader(r, b, 'تقرير الفئات (المصروفات)', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'تفصيل المصروفات حسب الفئة'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['الفئة', 'المبلغ', 'النسبة %'],
          rows.map((c) => [
            c['name'] as String, fmt(c['amount'] as double),
            '${(c['percentage'] as double).toStringAsFixed(1)}%',
          ]).toList(),
          totalsRows: [['الإجمالي', fmt(total), '100%']],
        ),
      ]),
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final total = rows.fold(0.0, (s, c) => s + (c['amount'] as double));

    return Column(children: [
      _TabBar2(
        title: 'تقرير الفئات', icon: Icons.category_outlined,
        pdfTitle: 'تقرير الفئات', pdfFilename: 'تقرير_الفئات.pdf',
        buildPdf: _buildPdf,
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          _ReportTable(
            headers: const ['الفئة', 'المبلغ', 'النسبة'],
            flexes: const [2, 1, 1],
            aligns: const [TextAlign.start, TextAlign.end, TextAlign.end],
            rows: rows.map((r) => [
              r['name'] as String,
              fmt(r['amount'] as double),
              '${(r['percentage'] as double).toStringAsFixed(1)}%',
            ]).toList(),
            totalsRow: ['الإجمالي', fmt(total), '100%'],
          ),
          if (total > 0) ...[
            const SizedBox(height: 20),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.bar_chart, size: 16, color: AppColors.primary),
                      SizedBox(width: 6),
                      Text('توزيع المصروفات بيانياً',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ]),
                    const SizedBox(height: 12),
                    ...rows.map((r) {
                      final pct = (r['percentage'] as double) / 100;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          SizedBox(width: 140,
                              child: Text(r['name'] as String,
                                  style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
                          const SizedBox(width: 8),
                          Expanded(child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: pct, minHeight: 14,
                              backgroundColor: context.colors.divider,
                              color: AppColors.expenseRed,
                            ),
                          )),
                          const SizedBox(width: 8),
                          SizedBox(width: 85,
                              child: Text(fmt(r['amount'] as double),
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                  textAlign: TextAlign.end)),
                        ]),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ]),
      )),
    ]);
  }
}

// ─── Tab 5: Monthly ───────────────────────────────────────────────────────────

class _MonthlyTab extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _MonthlyTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  List<Map<String, dynamic>> get _rows =>
      (companyId == null && accountId == null)
          ? data['monthlyData'] as List<Map<String, dynamic>>
          : _filteredMonthly(data, companyId, accountId);

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(28),
      textDirection: pw.TextDirection.rtl,
      footer: (ctx) => _pdfPageFooter(r, b, ctx),
      build: (_) => [
        _pdfHeader(r, b, 'التقرير الشهري', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'التحليل الشهري'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['الشهر', 'الدخل', 'منها حوالات', 'مصر. معاملات', 'فواتير', 'الصافي'],
          rows.map((m) => [
            _monthLabel(m['month'] as String),
            fmt(m['income'] as double), fmt(m['trIncome'] as double),
            fmt(m['txExpenses'] as double), fmt(m['ziadExpenses'] as double),
            fmt(m['net'] as double),
          ]).toList(),
          totalsRows: [[
            'الإجمالي',
            fmt(rows.fold(0.0, (s, m) => s + (m['income'] as double))),
            fmt(rows.fold(0.0, (s, m) => s + (m['trIncome'] as double))),
            fmt(rows.fold(0.0, (s, m) => s + (m['txExpenses'] as double))),
            fmt(rows.fold(0.0, (s, m) => s + (m['ziadExpenses'] as double))),
            fmt(rows.fold(0.0, (s, m) => s + (m['net'] as double))),
          ]],
        ),
      ],
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final rows = _rows;
    if (rows.isEmpty) {
      return Column(children: [
        _TabBar2(
          title: 'التحليل الشهري', icon: Icons.calendar_month_outlined,
          pdfTitle: 'التقرير الشهري', pdfFilename: 'تقرير_شهري.pdf',
          buildPdf: _buildPdf,
        ),
        Expanded(child: Center(child: Text('لا توجد بيانات',
            style: TextStyle(color: context.colors.textSecondary)))),
      ]);
    }

    final totI  = rows.fold(0.0, (s, m) => s + (m['income']      as double));
    final totTr = rows.fold(0.0, (s, m) => s + (m['trIncome']    as double));
    final totTx = rows.fold(0.0, (s, m) => s + (m['txExpenses']  as double));
    final totZ  = rows.fold(0.0, (s, m) => s + (m['ziadExpenses'] as double));
    final totN  = rows.fold(0.0, (s, m) => s + (m['net']         as double));

    return Column(children: [
      _TabBar2(
        title: 'التحليل الشهري', icon: Icons.calendar_month_outlined,
        pdfTitle: 'التقرير الشهري', pdfFilename: 'تقرير_شهري.pdf',
        buildPdf: _buildPdf,
      ),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['الشهر', 'الدخل', 'منها حوالات', 'مصر. معاملات', 'فواتير', 'الصافي'],
          flexes: const [1.6, 1, 1, 1, 1, 1],
          aligns: const [TextAlign.start, TextAlign.end, TextAlign.end,
                         TextAlign.end,   TextAlign.end, TextAlign.end],
          rows: rows.map((m) => [
            _monthLabel(m['month'] as String),
            fmt(m['income'] as double), fmt(m['trIncome'] as double),
            fmt(m['txExpenses'] as double), fmt(m['ziadExpenses'] as double),
            '${(m['net'] as double) >= 0 ? '+' : ''}${fmt(m['net'] as double)}',
          ]).toList(),
          totalsRow: ['الإجمالي', fmt(totI), fmt(totTr), fmt(totTx), fmt(totZ),
            '${totN >= 0 ? '+' : ''}${fmt(totN)}'],
        ),
      )),
    ]);
  }
}

// ─── Tab 6: Detailed ─────────────────────────────────────────────────────────

class _DetailedTab extends StatefulWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _DetailedTab({required this.data, required this.from, required this.to, this.companyId, this.accountId});
  @override State<_DetailedTab> createState() => _DetailedTabState();
}

class _DetailedTabState extends State<_DetailedTab>
    with SingleTickerProviderStateMixin {
  late TabController _sub;
  @override
  void initState() { super.initState(); _sub = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _sub.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        decoration: BoxDecoration(
          color: context.colors.headerBg,
          border: Border(bottom: BorderSide(color: context.colors.divider)),
        ),
        child: TabBar(
          controller: _sub,
          labelColor: AppColors.primary,
          unselectedLabelColor: context.colors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(icon: Icon(Icons.receipt_long, size: 16), text: 'المعاملات'),
            Tab(icon: Icon(Icons.swap_horiz, size: 16), text: 'التحويلات'),
            Tab(icon: Icon(Icons.credit_card, size: 16), text: 'فواتير البطاقات'),
          ],
        ),
      ),
      Expanded(child: TabBarView(controller: _sub, children: [
        _TxDetailList(data: widget.data, from: widget.from, to: widget.to, companyId: widget.companyId, accountId: widget.accountId),
        _TrDetailList(data: widget.data, from: widget.from, to: widget.to, companyId: widget.companyId, accountId: widget.accountId),
        _ZiadDetailList(data: widget.data, from: widget.from, to: widget.to, companyId: widget.companyId, accountId: widget.accountId),
      ])),
    ]);
  }
}

// ── Transactions detail list ───────────────────────────────────────────────

class _TxDetailList extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _TxDetailList({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final txList    = _filteredTx(data, companyId, accountId);
    final companies = data['companies'] as List;
    final categories = data['categories'] as List;

    String cName(int id) =>
        (companies.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;
    String catName(int id) =>
        (categories.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(24),
      textDirection: pw.TextDirection.rtl,
      footer: (ctx) => _pdfPageFooter(r, b, ctx),
      build: (_) => [
        _pdfHeader(r, b, 'تقرير المعاملات التفصيلي', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'قائمة المعاملات'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['التاريخ', 'النوع', 'الشركة', 'الفئة', 'البيان', 'المبلغ'],
          txList.map((t) => [
            DateFormatUtils.formatDate(t.date), t.type, cName(t.companyId),
            catName(t.categoryId), t.description, fmt(t.amount),
          ]).toList(),
          totalsRows: [[
            '${txList.length} سجل', '',
            fmt(txList.where((t) => t.type == 'دخل').fold(0.0, (s, t) => s + t.amount)),
            '',
            fmt(txList.where((t) => t.type != 'دخل').fold(0.0, (s, t) => s + t.amount)),
            '',
          ]],
        ),
      ],
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final txList    = _filteredTx(data, companyId, accountId);
    final companies = data['companies'] as List;
    final currencies = data['currencies'] as List;
    final categories = data['categories'] as List;

    String n(List list, int id) =>
        (list.where((e) => e.id == id).firstOrNull?.name ?? '—') as String;
    String sym(int id) =>
        (currencies.where((c) => c.id == id).firstOrNull?.symbol ?? '') as String;

    final totI = txList.where((t) => t.type == 'دخل').fold(0.0, (s, t) => s + t.amount);
    final totE = txList.where((t) => t.type != 'دخل').fold(0.0, (s, t) => s + t.amount);

    return Column(children: [
      _TabBar2(
        title: 'المعاملات التفصيلية', icon: Icons.receipt_long,
        pdfTitle: 'تقرير المعاملات', pdfFilename: 'تقرير_المعاملات.pdf',
        buildPdf: _buildPdf,
      ),
      _StripBar(items: [
        _StripItem('العدد', '${txList.length}', AppColors.primary),
        _StripItem('إجمالي الدخل', fmt(totI), AppColors.incomeGreen),
        _StripItem('إجمالي المصروفات', fmt(totE), AppColors.expenseRed),
        _StripItem('الصافي', fmt(totI - totE), _netColor(totI - totE)),
      ]),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['التاريخ', 'النوع', 'الشركة', 'البيان', 'الفئة', 'المبلغ'],
          flexes: const [1.1, 0.8, 1.4, 2, 1.2, 1],
          aligns: const [TextAlign.start, TextAlign.center, TextAlign.start,
                         TextAlign.start, TextAlign.start,  TextAlign.end],
          rows: txList.map((t) => [
            DateFormatUtils.formatDate(t.date), t.type,
            n(companies, t.companyId), t.description,
            n(categories, t.categoryId),
            '${fmt(t.amount)} ${sym(t.currencyId)}',
          ]).toList(),
          totalsRow: ['الإجمالي', '${txList.length}', '', '',
            '↑${fmt(totI)}', '↓${fmt(totE)}'],
        ),
      )),
    ]);
  }
}

// ── Transfers detail list ──────────────────────────────────────────────────

class _TrDetailList extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _TrDetailList({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final trList    = _filteredTr(data, companyId, accountId);
    final companies = data['companies'] as List;

    String cName(int id) =>
        (companies.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(24),
      textDirection: pw.TextDirection.rtl,
      footer: (ctx) => _pdfPageFooter(r, b, ctx),
      build: (_) => [
        _pdfHeader(r, b, 'تقرير التحويلات التفصيلي', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'قائمة التحويلات'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['التاريخ', 'الشركة', 'المبلغ', 'البيان', 'الحالة'],
          trList.map((t) => [
            DateFormatUtils.formatDate(t.dateTime), cName(t.fromCompanyId),
            fmt(t.amount), t.description, t.status,
          ]).toList(),
          totalsRows: [['${trList.length} تحويل', '',
            fmt(trList.fold(0.0, (s, t) => s + t.amount)), '', '']],
        ),
      ],
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final trList    = _filteredTr(data, companyId, accountId);
    final companies = data['companies'] as List;
    final currencies = data['currencies'] as List;

    String cName(int id) =>
        (companies.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;
    String sym(int id) =>
        (currencies.where((c) => c.id == id).firstOrNull?.symbol ?? '') as String;

    final confirmed = trList.where((t) => t.isConfirmed).toList();
    final totConf   = confirmed.fold(0.0, (s, t) => s + t.amount);
    final totAll    = trList.fold(0.0, (s, t) => s + t.amount);

    return Column(children: [
      _TabBar2(
        title: 'التحويلات التفصيلية', icon: Icons.swap_horiz,
        pdfTitle: 'تقرير التحويلات', pdfFilename: 'تقرير_التحويلات.pdf',
        buildPdf: _buildPdf,
      ),
      _StripBar(items: [
        _StripItem('الإجمالي', '${trList.length}', AppColors.primary),
        _StripItem('مؤكدة', '${confirmed.length}', AppColors.incomeGreen),
        _StripItem('مبلغ المؤكدة', fmt(totConf), AppColors.pendingOrange),
        _StripItem('الكلي', fmt(totAll), AppColors.expenseRed),
      ]),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['التاريخ', 'الشركة', 'المبلغ', 'البيان', 'الحالة'],
          flexes: const [1.1, 1.5, 1, 2, 1],
          aligns: const [TextAlign.start, TextAlign.start, TextAlign.end,
                         TextAlign.start, TextAlign.center],
          rows: trList.map((t) => [
            DateFormatUtils.formatDate(t.dateTime), cName(t.fromCompanyId),
            '${fmt(t.amount)} ${sym(t.currencyId)}',
            t.description, t.status,
          ]).toList(),
          totalsRow: ['الإجمالي', '${trList.length}', fmt(totAll), '', '${confirmed.length} مؤكد'],
        ),
      )),
    ]);
  }
}

// ── Ziad cards detail list ─────────────────────────────────────────────────

class _ZiadDetailList extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime from, to;
  final int? companyId, accountId;
  const _ZiadDetailList({required this.data, required this.from, required this.to, this.companyId, this.accountId});

  Future<Uint8List> _buildPdf() async {
    final fonts = await _loadFonts();
    final r = fonts.regular; final b = fonts.bold;
    final fmt = NumberFormatUtils.formatAmount;
    final zList     = _filteredZiad(data, companyId, accountId);
    final companies = data['companies'] as List;

    String cName(int id) =>
        (companies.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(24),
      textDirection: pw.TextDirection.rtl,
      footer: (ctx) => _pdfPageFooter(r, b, ctx),
      build: (_) => [
        _pdfHeader(r, b, 'تقرير فواتير البطاقات', from, to),
        pw.SizedBox(height: 14),
        _pdfSection(r, b, 'قائمة فواتير البطاقات'),
        pw.SizedBox(height: 6),
        _pdfTable(r, b,
          ['التاريخ', 'الشركة', 'المبلغ', 'البيان'],
          zList.map((z) => [
            DateFormatUtils.formatDate(z.date), cName(z.companyId),
            fmt(z.amount), z.description,
          ]).toList(),
          totalsRows: [['${zList.length} بطاقة', '',
            fmt(zList.fold(0.0, (s, z) => s + z.amount)), '']],
        ),
      ],
    ));
    return Uint8List.fromList(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormatUtils.formatAmount;
    final zList     = _filteredZiad(data, companyId, accountId);
    final companies = data['companies'] as List;
    final currencies = data['currencies'] as List;

    String cName(int id) =>
        (companies.where((c) => c.id == id).firstOrNull?.name ?? '—') as String;
    String sym(int id) =>
        (currencies.where((c) => c.id == id).firstOrNull?.symbol ?? '') as String;

    final total = zList.fold(0.0, (s, z) => s + z.amount);

    return Column(children: [
      _TabBar2(
        title: 'فواتير البطاقات', icon: Icons.credit_card,
        pdfTitle: 'تقرير فواتير البطاقات', pdfFilename: 'تقرير_فواتير_البطاقات.pdf',
        buildPdf: _buildPdf,
      ),
      _StripBar(items: [
        _StripItem('عدد البطاقات', '${zList.length}', AppColors.primary),
        _StripItem('الإجمالي', fmt(total), Colors.purple),
      ]),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _ReportTable(
          headers: const ['التاريخ', 'الشركة', 'المبلغ', 'البيان'],
          flexes: const [1.1, 1.5, 1, 2],
          aligns: const [TextAlign.start, TextAlign.start, TextAlign.end, TextAlign.start],
          rows: zList.map((z) => [
            DateFormatUtils.formatDate(z.date), cName(z.companyId),
            '${fmt(z.amount)} ${sym(z.currencyId)}', z.description,
          ]).toList(),
          totalsRow: ['الإجمالي', '${zList.length} بطاقة', fmt(total), ''],
        ),
      )),
    ]);
  }
}

// ─── Strip bar (summary figures at top of detailed lists) ────────────────────

class _StripItem {
  final String label, value;
  final Color color;
  const _StripItem(this.label, this.value, this.color);
}

class _StripBar extends StatelessWidget {
  final List<_StripItem> items;
  const _StripBar({required this.items});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    color: context.colors.headerBg,
    child: Row(children: items.map((i) => Expanded(child: Column(children: [
      Text(i.value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: i.color)),
      Text(i.label, style: TextStyle(fontSize: 10, color: context.colors.textSecondary)),
    ]))).toList()),
  );
}

// ─── Filter bar ───────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final List companies;
  final List accounts;
  final int? companyId;
  final int? accountId;
  final ValueChanged<int?> onCompanyChanged;
  final ValueChanged<int?> onAccountChanged;
  final VoidCallback onClear;

  const _FilterBar({
    required this.companies,
    required this.accounts,
    required this.companyId,
    required this.accountId,
    required this.onCompanyChanged,
    required this.onAccountChanged,
    required this.onClear,
  });

  int get _activeCount => (companyId != null ? 1 : 0) + (accountId != null ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final active = _activeCount;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.card,
        border: Border(bottom: BorderSide(color: context.colors.divider)),
      ),
      child: Row(children: [
        // Label — fixed, won't shrink
        const Icon(Icons.filter_list, size: 15, color: AppColors.primary),
        const SizedBox(width: 4),
        const Text('فلترة:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
        const SizedBox(width: 8),

        // Company — fills available space equally
        Expanded(
          child: DropdownButtonFormField<int?>(
            initialValue: companyId,
            isDense: true,
            decoration: const InputDecoration(
              labelText: 'الشركة',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('الكل', overflow: TextOverflow.ellipsis)),
              ...companies.map((c) => DropdownMenuItem<int>(
                  value: c.id as int,
                  child: Text(c.name as String, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: onCompanyChanged,
          ),
        ),
        const SizedBox(width: 8),

        // Account — fills available space equally
        Expanded(
          child: DropdownButtonFormField<int?>(
            initialValue: accountId,
            isDense: true,
            decoration: const InputDecoration(
              labelText: 'الحساب',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('الكل', overflow: TextOverflow.ellipsis)),
              ...accounts.map((a) => DropdownMenuItem<int>(
                  value: a.id as int,
                  child: Text(a.name as String, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: onAccountChanged,
          ),
        ),

        // Clear — only shown when filters are active
        if (active > 0) ...[
          const SizedBox(width: 8),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Tooltip(
              message: 'إزالة جميع الفلاتر',
              child: InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.expenseRed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.expenseRed.withValues(alpha: 0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.close, size: 12, color: AppColors.expenseRed),
                    const SizedBox(width: 3),
                    Text('إزالة ($active)',
                        style: const TextStyle(fontSize: 11, color: AppColors.expenseRed, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
