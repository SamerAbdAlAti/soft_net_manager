import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/form_fields/amount_field.dart';
import '../../../../shared/widgets/form_fields/date_field.dart';
import '../../../../shared/widgets/form_fields/dropdown_field.dart';
import '../../../../shared/widgets/image_viewer_widget.dart';
import '../../../../shared/widgets/period_filter_widget.dart';
import '../../domain/entities/ziad_card_entity.dart';
import '../cubit/ziad_cards_cubit.dart';

class ZiadCardsPage extends StatefulWidget {
  const ZiadCardsPage({super.key});
  @override
  State<ZiadCardsPage> createState() => _ZiadCardsPageState();
}

class _ZiadCardsPageState extends State<ZiadCardsPage> {
  late DateTime _from, _to;
  int? _companyId, _accountId;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _displayCount = AppConstants.pageSize;

  @override
  void initState() {
    super.initState();
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 200) {
        setState(() => _displayCount += AppConstants.pageSize);
      }
    });
    _load();
  }

  @override
  void dispose() { _searchCtrl.dispose(); _scrollCtrl.dispose(); super.dispose(); }

  void _load() {
    _displayCount = AppConstants.pageSize;
    context.read<ZiadCardsCubit>().load(
      from: _from, to: _to, companyId: _companyId, accountId: _accountId,
      searchText: _searchCtrl.text.isEmpty ? null : _searchCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LookupsCubit>()..loadAll(),
      child: Builder(builder: (ctx) {
        final lookups = ctx.watch<LookupsCubit>().state;
        return Scaffold(
          appBar: AppBar(title: const Text('فواتير البطاقات')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showDialog(ctx, null, lookups),
            icon: const Icon(Icons.add), label: const Text('إضافة بطاقة'),
          ),
          body: Column(children: [
            _buildFilters(ctx, lookups),
            Expanded(child: _buildTable(ctx, lookups)),
          ]),
        );
      }),
    );
  }

  Widget _buildFilters(BuildContext ctx, LookupsState lookups) {
    final loaded = lookups is LookupsLoaded ? lookups : null;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          PeriodFilterWidget(from: _from, to: _to,
            onFromChanged: (d) { setState(() => _from = d); _load(); },
            onToChanged: (d) { setState(() => _to = d); _load(); }),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: DropdownButtonFormField<int?>(
              initialValue: _companyId, isDense: true,
              decoration: const InputDecoration(labelText: 'الشركة', isDense: true),
              items: [const DropdownMenuItem(value: null, child: Text('الكل')),
                ...(loaded?.activeCompanies ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))],
              onChanged: (v) { setState(() => _companyId = v); _load(); },
            )),
            const SizedBox(width: 8),
            Expanded(child: DropdownButtonFormField<int?>(
              initialValue: _accountId, isDense: true,
              decoration: const InputDecoration(labelText: 'الحساب', isDense: true),
              items: [const DropdownMenuItem(value: null, child: Text('الكل')),
                ...(loaded?.activeAccounts ?? []).map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))],
              onChanged: (v) { setState(() => _accountId = v); _load(); },
            )),
            const SizedBox(width: 8),
            SizedBox(width: 200, child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(labelText: 'بحث', prefixIcon: Icon(Icons.search, size: 18), isDense: true),
              onChanged: (_) => _load(),
            )),
          ]),
        ]),
      ),
    );
  }

  Widget _buildTable(BuildContext ctx, LookupsState lookups) {
    return BlocBuilder<ZiadCardsCubit, ZiadCardsState>(
      builder: (context, state) {
        if (state is ZiadCardsLoading) return const Center(child: CircularProgressIndicator());
        if (state is ZiadCardsError) return Center(child: Text('خطأ: ${state.message}'));
        if (state is! ZiadCardsLoaded || state.items.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.credit_card, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text('لا توجد بطاقات', style: TextStyle(color: context.colors.textSecondary)),
          ]));
        }
        final loaded = lookups is LookupsLoaded ? lookups : null;
        final items = state.items.take(_displayCount).toList();

        return SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 12,
                showCheckboxColumn: false,
                columns: const [
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('الشركة')),
                  DataColumn(label: Text('الحساب')),
                  DataColumn(label: Text('المبلغ'), numeric: true),
                  DataColumn(label: Text('العملة')),
                  DataColumn(label: Text('البيان')),
                  DataColumn(label: Text('ملاحظة')),
                  DataColumn(label: Text('صورة الفاتورة')),
                  DataColumn(label: Text('إجراءات')),
                ],
                rows: items.map((c) {
                  final company = loaded?.companies.where((co) => co.id == c.companyId).firstOrNull;
                  final account = loaded?.accounts.where((a) => a.id == c.accountId).firstOrNull;
                  final currency = loaded?.currencies.where((cu) => cu.id == c.currencyId).firstOrNull;
                  return DataRow(
                    onSelectChanged: (_) => showDialog(
                      context: context,
                      builder: (_) => _ZiadCardDetailsDialog(
                        card: c,
                        companyName: company?.name ?? '—',
                        accountName: account?.name ?? '—',
                        currencyName: currency?.name ?? '—',
                        currencySymbol: currency?.symbol ?? '—',
                      ),
                    ),
                    cells: [
                    DataCell(Text(DateFormatUtils.formatDate(c.date), style: const TextStyle(fontSize: 12))),
                    DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(account?.name ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(NumberFormatUtils.formatAmount(c.amount), style: const TextStyle(fontSize: 12, color: AppColors.expenseRed, fontWeight: FontWeight.w600))),
                    DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(SizedBox(width: 120, child: Text(c.description, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                    DataCell(SizedBox(width: 100, child: Text(c.note, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                    DataCell(ImageThumbnail(filePath: c.invoiceFilePath)),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit, size: 16), color: AppColors.primary,
                          onPressed: () => _showDialog(context, c, lookups)),
                      IconButton(icon: const Icon(Icons.delete, size: 16), color: AppColors.expenseRed,
                          onPressed: () async {
                            if (await showConfirmDialog(context)) {
                              if (context.mounted) context.read<ZiadCardsCubit>().delete(c.id);
                            }
                          }),
                    ])),
                  ]);
                }).toList(),
              ),
            ),
            if (_displayCount < state.items.length)
              const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
          ]),
        );
      },
    );
  }

  void _showDialog(BuildContext ctx, ZiadCardEntity? card, LookupsState lookups) {
    showDialog(
      context: ctx,
      builder: (_) => _ZiadCardDialog(
        card: card,
        loaded: lookups is LookupsLoaded ? lookups : null,
        onSave: (c) => card == null
            ? ctx.read<ZiadCardsCubit>().add(c)
            : ctx.read<ZiadCardsCubit>().update(c),
      ),
    );
  }
}

class _ZiadCardDialog extends StatefulWidget {
  final ZiadCardEntity? card;
  final LookupsLoaded? loaded;
  final ValueChanged<ZiadCardEntity> onSave;
  const _ZiadCardDialog({this.card, this.loaded, required this.onSave});
  @override
  State<_ZiadCardDialog> createState() => _ZiadCardDialogState();
}

class _ZiadCardDialogState extends State<_ZiadCardDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  int? _companyId, _accountId, _currencyId;
  String _imagePath = '';
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final c = widget.card;
    _date = c?.date ?? DateTime.now();
    _companyId = c?.companyId == 0 ? null : c?.companyId;
    _accountId = c?.accountId == 0 ? null : c?.accountId;
    _currencyId = c?.currencyId == 0 ? null : c?.currencyId;
    _imagePath = c?.invoiceFilePath ?? '';
    _amountCtrl.text = c != null ? c.amount.toStringAsFixed(2) : '';
    _descCtrl.text = c?.description ?? '';
    _noteCtrl.text = c?.note ?? '';
    if (_currencyId == null) {
      final shekel = widget.loaded?.activeCurrencies.where((cu) => cu.name == 'شيكل').firstOrNull;
      _currencyId = shekel?.id ?? widget.loaded?.activeCurrencies.firstOrNull?.id;
    }
    if (_companyId == null) _companyId = widget.loaded?.activeCompanies.firstOrNull?.id;
    if (_accountId == null) _accountId = widget.loaded?.activeAccounts.firstOrNull?.id;
  }

  @override
  void dispose() { _amountCtrl.dispose(); _descCtrl.dispose(); _noteCtrl.dispose(); super.dispose(); }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null) return;
    final src = File(result.files.single.path!);
    final docsDir = await getApplicationDocumentsDirectory();
    final imgDir = Directory(p.join(docsDir.path, 'images'));
    if (!imgDir.existsSync()) imgDir.createSync(recursive: true);
    final dest = File(p.join(imgDir.path, p.basename(src.path)));
    await src.copy(dest.path);
    setState(() => _imagePath = dest.path);
  }

  @override
  Widget build(BuildContext context) {
    final loaded = widget.loaded;
    return AlertDialog(
      title: Text(widget.card == null ? 'إضافة بطاقة' : 'تعديل بطاقة'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DateField(label: 'التاريخ', value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: DropdownField<int?>(
                  label: 'الشركة', value: _companyId,
                  items: (loaded?.activeCompanies ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                  onChanged: (v) => setState(() => _companyId = v),
                  validator: (v) => v == null ? 'مطلوب' : null,
                )),
                const SizedBox(width: 12),
                Expanded(child: DropdownField<int?>(
                  label: 'الحساب', value: _accountId,
                  items: (loaded?.activeAccounts ?? []).map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                  onChanged: (v) => setState(() => _accountId = v),
                  validator: (v) => v == null ? 'مطلوب' : null,
                )),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: AmountField(label: 'المبلغ', controller: _amountCtrl)),
                const SizedBox(width: 12),
                Expanded(child: DropdownField<int?>(
                  label: 'العملة', value: _currencyId,
                  items: (loaded?.activeCurrencies ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} ${c.symbol}'))).toList(),
                  onChanged: (v) => setState(() => _currencyId = v),
                  validator: (v) => v == null ? 'مطلوب' : null,
                )),
              ]),
              const SizedBox(height: 12),
              TextFormField(controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'البيان'),
                validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة')),
              const SizedBox(height: 12),
              Row(children: [
                ElevatedButton.icon(onPressed: _pickImage,
                  icon: const Icon(Icons.attach_file, size: 16), label: const Text('صورة الفاتورة')),
                const SizedBox(width: 8),
                if (_imagePath.isNotEmpty) ImageThumbnail(filePath: _imagePath, size: 48),
              ]),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            widget.onSave(ZiadCardEntity(
              id: widget.card?.id ?? 0,
              date: _date,
              companyId: _companyId!,
              accountId: _accountId!,
              amount: double.parse(_amountCtrl.text),
              currencyId: _currencyId!,
              description: _descCtrl.text,
              note: _noteCtrl.text,
              invoiceFilePath: _imagePath,
            ));
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

// ─── Ziad Card Details Dialog ─────────────────────────────────────────────────

class _ZiadCardDetailsDialog extends StatelessWidget {
  final ZiadCardEntity card;
  final String companyName;
  final String accountName;
  final String currencyName;
  final String currencySymbol;

  const _ZiadCardDetailsDialog({
    required this.card,
    required this.companyName,
    required this.accountName,
    required this.currencyName,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              color: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              child: Row(children: [
                const Icon(Icons.credit_card, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      '${NumberFormatUtils.formatAmount(card.amount)} $currencySymbol',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormatUtils.formatDate(card.date),
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ]),
                ),
              ]),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  _DetailItem(icon: Icons.calendar_today, label: 'التاريخ',
                      value: DateFormatUtils.formatDate(card.date)),
                  _DetailItem(icon: Icons.business, label: 'الشركة', value: companyName),
                  _DetailItem(icon: Icons.account_balance, label: 'الحساب', value: accountName),
                  _DetailItem(icon: Icons.monetization_on_outlined, label: 'العملة',
                      value: '$currencyName ($currencySymbol)'),
                  _DetailItem(icon: Icons.attach_money, label: 'المبلغ',
                      value: NumberFormatUtils.formatAmount(card.amount)),
                  _DetailItem(icon: Icons.notes, label: 'البيان', value: card.description),
                  if (card.note.isNotEmpty)
                    _DetailItem(icon: Icons.comment_outlined, label: 'ملاحظة', value: card.note),
                  if (card.invoiceFilePath.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ImageThumbnail(filePath: card.invoiceFilePath, size: 80),
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إغلاق'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: context.colors.textSecondary),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          child: Text(label,
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
        ),
        Expanded(
          child: Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.colors.textPrimary)),
        ),
      ]),
    );
  }
}
