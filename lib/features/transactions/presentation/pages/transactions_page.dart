import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
import '../../../../shared/widgets/period_filter_widget.dart';
import '../../domain/entities/transaction_entity.dart';
import '../cubit/transactions_cubit.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  late DateTime _from;
  late DateTime _to;
  int? _companyId;
  int? _accountId;
  String? _type;
  int? _categoryId;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _displayCount = AppConstants.pageSize;

  @override
  void initState() {
    super.initState();
    _from = DateFormatUtils.startOfCurrentMonth;
    _to = DateFormatUtils.today;
    _scrollCtrl.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 200) {
      setState(() => _displayCount += AppConstants.pageSize);
    }
  }

  void _load() {
    _displayCount = AppConstants.pageSize;
    context.read<TransactionsCubit>().load(
          from: _from, to: _to, companyId: _companyId,
          accountId: _accountId, type: _type, categoryId: _categoryId,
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
          appBar: AppBar(title: const Text('المعاملات')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showDialog(ctx, null, lookups),
            icon: const Icon(Icons.add),
            label: const Text('إضافة معاملة'),
          ),
          body: Column(
            children: [
              _buildFilters(ctx, lookups),
              Expanded(child: _buildTable(ctx, lookups)),
            ],
          ),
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
        child: Column(
          children: [
            PeriodFilterWidget(
              from: _from, to: _to,
              onFromChanged: (d) { setState(() => _from = d); _load(); },
              onToChanged: (d) { setState(() => _to = d); _load(); },
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _filterDropdown<int?>(
                'الشركة', _companyId,
                [const DropdownMenuItem(value: null, child: Text('الكل')),
                  ...(loaded?.activeCompanies ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))],
                (v) { setState(() => _companyId = v); _load(); },
              )),
              const SizedBox(width: 8),
              Expanded(child: _filterDropdown<int?>(
                'الحساب', _accountId,
                [const DropdownMenuItem(value: null, child: Text('الكل')),
                  ...(loaded?.activeAccounts ?? []).map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))],
                (v) { setState(() => _accountId = v); _load(); },
              )),
              const SizedBox(width: 8),
              Expanded(child: _filterDropdown<String?>(
                'النوع', _type,
                [const DropdownMenuItem(value: null, child: Text('الكل')),
                  const DropdownMenuItem(value: 'دخل', child: Text('دخل')),
                  const DropdownMenuItem(value: 'مصروف', child: Text('مصروف'))],
                (v) { setState(() => _type = v); _load(); },
              )),
              const SizedBox(width: 8),
              Expanded(child: _filterDropdown<int?>(
                'الفئة', _categoryId,
                [const DropdownMenuItem(value: null, child: Text('الكل')),
                  ...(loaded?.activeCategories ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))],
                (v) { setState(() => _categoryId = v); _load(); },
              )),
              const SizedBox(width: 8),
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'بحث', prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                  ),
                  onChanged: (_) => _load(),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown<T>(String label, T value, List<DropdownMenuItem<T>> items, ValueChanged<T> onChanged) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      items: items,
      onChanged: (v) => onChanged(v as T),
      isDense: true,
      decoration: InputDecoration(labelText: label, isDense: true),
    );
  }

  Widget _buildTable(BuildContext ctx, LookupsState lookups) {
    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (context, state) {
        if (state is TransactionsLoading) return const Center(child: CircularProgressIndicator());
        if (state is TransactionsError) return Center(child: Text('خطأ: ${state.message}'));
        if (state is! TransactionsLoaded || state.items.isEmpty) {
          return Center(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text('لا توجد معاملات', style: TextStyle(color: context.colors.textSecondary)),
            ],
          ));
        }

        final loaded = lookups is LookupsLoaded ? lookups : null;
        final items = state.items;
        final visible = items.take(_displayCount).toList();

        // Compute cumulative balances
        double cumulative = 0;
        final cumulatives = <double>[];
        for (final tx in items) {
          cumulative += tx.type == 'دخل' ? tx.amount : -tx.amount;
          cumulatives.add(cumulative);
        }

        return SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 12,
                  dataRowMinHeight: 40,
                  dataRowMaxHeight: 52,
                  columns: const [
                    DataColumn(label: Text('التاريخ')),
                    DataColumn(label: Text('الشركة')),
                    DataColumn(label: Text('الحساب')),
                    DataColumn(label: Text('النوع')),
                    DataColumn(label: Text('المبلغ'), numeric: true),
                    DataColumn(label: Text('العملة')),
                    DataColumn(label: Text('البيان')),
                    DataColumn(label: Text('الفئة')),
                    DataColumn(label: Text('دخل'), numeric: true),
                    DataColumn(label: Text('مصروف'), numeric: true),
                    DataColumn(label: Text('الرصيد التراكمي'), numeric: true),
                    DataColumn(label: Text('ملاحظة')),
                    DataColumn(label: Text('إجراءات')),
                  ],
                  rows: List.generate(visible.length, (i) {
                    final tx = visible[i];
                    final company = loaded?.companies.where((c) => c.id == tx.companyId).firstOrNull;
                    final account = loaded?.accounts.where((a) => a.id == tx.accountId).firstOrNull;
                    final currency = loaded?.currencies.where((c) => c.id == tx.currencyId).firstOrNull;
                    final category = loaded?.categories.where((c) => c.id == tx.categoryId).firstOrNull;
                    final cum = cumulatives[i];
                    final isIncome = tx.type == 'دخل';

                    return DataRow(cells: [
                      DataCell(Text(DateFormatUtils.formatDate(tx.date), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(account?.name ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isIncome ? AppColors.incomeGreen : AppColors.expenseRed).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(tx.type, style: TextStyle(fontSize: 11, color: isIncome ? AppColors.incomeGreen : AppColors.expenseRed, fontWeight: FontWeight.w600)),
                      )),
                      DataCell(Text(NumberFormatUtils.formatAmount(tx.amount), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(SizedBox(width: 120, child: Text(tx.description, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                      DataCell(Text(category?.name ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(isIncome ? NumberFormatUtils.formatAmount(tx.amount) : '—',
                          style: const TextStyle(fontSize: 12, color: AppColors.incomeGreen))),
                      DataCell(Text(!isIncome ? NumberFormatUtils.formatAmount(tx.amount) : '—',
                          style: const TextStyle(fontSize: 12, color: AppColors.expenseRed))),
                      DataCell(Text(NumberFormatUtils.formatAmount(cum),
                          style: TextStyle(fontSize: 12, color: cum >= 0 ? AppColors.incomeGreen : AppColors.expenseRed, fontWeight: FontWeight.w600))),
                      DataCell(SizedBox(width: 100, child: Text(tx.note, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                      DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.edit, size: 16), color: AppColors.primary,
                            onPressed: () => _showDialog(context, tx, lookups)),
                        IconButton(icon: const Icon(Icons.delete, size: 16), color: AppColors.expenseRed,
                            onPressed: () async {
                              if (await showConfirmDialog(context)) {
                                if (context.mounted) context.read<TransactionsCubit>().delete(tx.id);
                              }
                            }),
                      ])),
                    ]);
                  }),
                ),
              ),
              if (_displayCount < items.length)
                const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
            ],
          ),
        );
      },
    );
  }

  void _showDialog(BuildContext ctx, TransactionEntity? tx, LookupsState lookups) {
    final loaded = lookups is LookupsLoaded ? lookups : null;
    showDialog(
      context: ctx,
      builder: (_) => _TransactionDialog(
        transaction: tx,
        loaded: loaded,
        onSave: (newTx) {
          if (tx == null) {
            ctx.read<TransactionsCubit>().add(newTx);
          } else {
            ctx.read<TransactionsCubit>().update(newTx);
          }
        },
      ),
    );
  }
}

class _TransactionDialog extends StatefulWidget {
  final TransactionEntity? transaction;
  final LookupsLoaded? loaded;
  final ValueChanged<TransactionEntity> onSave;

  const _TransactionDialog({this.transaction, this.loaded, required this.onSave});

  @override
  State<_TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends State<_TransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  int? _companyId;
  int? _accountId;
  String _type = 'دخل';
  int? _currencyId;
  int? _categoryId;
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _date = tx?.date ?? DateTime.now();
    _companyId = tx?.companyId == 0 ? null : tx?.companyId;
    _accountId = tx?.accountId == 0 ? null : tx?.accountId;
    _type = tx?.type ?? 'دخل';
    _currencyId = tx?.currencyId == 0 ? null : tx?.currencyId;
    _categoryId = tx?.categoryId == 0 ? null : tx?.categoryId;
    _amountCtrl.text = tx != null ? tx.amount.toStringAsFixed(2) : '';
    _descCtrl.text = tx?.description ?? '';
    _noteCtrl.text = tx?.note ?? '';

    // Default currency to شيكل
    if (_currencyId == null && widget.loaded != null) {
      final shekel = widget.loaded!.activeCurrencies.where((c) => c.name == 'شيكل').firstOrNull;
      _currencyId = shekel?.id ?? widget.loaded!.activeCurrencies.firstOrNull?.id;
    }
    if (_companyId == null) _companyId = widget.loaded?.activeCompanies.firstOrNull?.id;
    if (_accountId == null) _accountId = widget.loaded?.activeAccounts.firstOrNull?.id;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = widget.loaded;
    return AlertDialog(
      title: Text(widget.transaction == null ? 'إضافة معاملة' : 'تعديل معاملة'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                  Expanded(child: DropdownField<String>(
                    label: 'النوع', value: _type,
                    items: const [
                      DropdownMenuItem(value: 'دخل', child: Text('دخل')),
                      DropdownMenuItem(value: 'مصروف', child: Text('مصروف')),
                    ],
                    onChanged: (v) => setState(() => _type = v ?? 'دخل'),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: DropdownField<int?>(
                    label: 'العملة', value: _currencyId,
                    items: (loaded?.activeCurrencies ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} ${c.symbol}'))).toList(),
                    onChanged: (v) => setState(() => _currencyId = v),
                    validator: (v) => v == null ? 'مطلوب' : null,
                  )),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: AmountField(label: 'المبلغ', controller: _amountCtrl)),
                  const SizedBox(width: 12),
                  Expanded(child: DropdownField<int?>(
                    label: 'الفئة', value: _categoryId,
                    items: [const DropdownMenuItem(value: null, child: Text('بدون فئة')),
                      ...(loaded?.activeCategories ?? []).map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))],
                    onChanged: (v) => setState(() => _categoryId = v),
                  )),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(labelText: 'البيان'),
                  validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(labelText: 'ملاحظة'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            widget.onSave(TransactionEntity(
              id: widget.transaction?.id ?? 0,
              date: _date,
              companyId: _companyId!,
              accountId: _accountId!,
              type: _type,
              amount: double.parse(_amountCtrl.text),
              currencyId: _currencyId!,
              description: _descCtrl.text,
              categoryId: _categoryId ?? 0,
              note: _noteCtrl.text,
            ));
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
