import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/state/date_range_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/utils/number_format_utils.dart';
import '../../../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/form_fields/amount_field.dart';
import '../../../../shared/widgets/form_fields/date_field.dart';
import '../../../../shared/widgets/form_fields/dropdown_field.dart';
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
    final range = context.read<DateRangeCubit>().state;
    _from = range.from;
    _to = range.to;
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
    return BlocListener<DateRangeCubit, DateRangeState>(
      listenWhen: (prev, curr) => curr.from != _from || curr.to != _to,
      listener: (_, state) { setState(() { _from = state.from; _to = state.to; }); _load(); },
      child: BlocProvider(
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
      ),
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

        // Compute cumulative balances for all items
        double cumulative = 0;
        final cumulatives = <double>[];
        for (final tx in items) {
          cumulative += tx.type == 'دخل' ? tx.amount : -tx.amount;
          cumulatives.add(cumulative);
        }

        return SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  const _TransactionTableHeader(),
                  ...List.generate(visible.length, (i) {
                    final tx = visible[i];
                    final company = loaded?.companies.where((c) => c.id == tx.companyId).firstOrNull;
                    final account = loaded?.accounts.where((a) => a.id == tx.accountId).firstOrNull;
                    final currency = loaded?.currencies.where((c) => c.id == tx.currencyId).firstOrNull;
                    final category = loaded?.categories.where((c) => c.id == tx.categoryId).firstOrNull;
                    final cum = cumulatives[i];
                    return _TransactionRow(
                      transaction: tx,
                      companyName: company?.name ?? '—',
                      accountName: account?.name ?? '—',
                      currencySymbol: currency?.symbol ?? '—',
                      currencyName: currency?.name ?? '—',
                      categoryName: category?.name ?? '—',
                      cumulativeBalance: cum,
                      isEven: i.isEven,
                      onEdit: () => _showDialog(context, tx, lookups),
                      onDelete: () async {
                        if (await showConfirmDialog(context)) {
                          if (context.mounted) context.read<TransactionsCubit>().delete(tx.id);
                        }
                      },
                      onDetails: () => showDialog(
                        context: context,
                        builder: (_) => _TransactionDetailsDialog(
                          transaction: tx,
                          companyName: company?.name ?? '—',
                          accountName: account?.name ?? '—',
                          currencyName: currency?.name ?? '—',
                          currencySymbol: currency?.symbol ?? '—',
                          categoryName: category?.name ?? '—',
                          cumulativeBalance: cum,
                        ),
                      ),
                    );
                  }),
                ]),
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

// ─── Transaction Table Header ─────────────────────────────────────────────────

class _TransactionTableHeader extends StatelessWidget {
  const _TransactionTableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.headerBg,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(children: [
        SizedBox(
          width: 72,
          child: Text('النوع',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        SizedBox(
          width: 100,
          child: Text('التاريخ',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        Expanded(
          flex: 2,
          child: Text('الشركة',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        Expanded(
          flex: 2,
          child: Text('البيان',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        SizedBox(
          width: 110,
          child: Text('المبلغ',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        SizedBox(
          width: 120,
          child: Text('الرصيد التراكمي',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        SizedBox(
          width: 100,
          child: Text('إجراءات',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
      ]),
    );
  }
}

// ─── Transaction Row ──────────────────────────────────────────────────────────

class _TransactionRow extends StatelessWidget {
  final TransactionEntity transaction;
  final String companyName;
  final String accountName;
  final String currencySymbol;
  final String currencyName;
  final String categoryName;
  final double cumulativeBalance;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDetails;

  const _TransactionRow({
    required this.transaction,
    required this.companyName,
    required this.accountName,
    required this.currencySymbol,
    required this.currencyName,
    required this.categoryName,
    required this.cumulativeBalance,
    required this.isEven,
    required this.onEdit,
    required this.onDelete,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'دخل';
    final typeColor = isIncome ? AppColors.incomeGreen : AppColors.expenseRed;
    final amountColor = isIncome ? AppColors.incomeGreen : AppColors.expenseRed;
    final cumColor = cumulativeBalance >= 0 ? AppColors.incomeGreen : AppColors.expenseRed;
    final rowBg = isEven
        ? context.colors.card.withValues(alpha: 0.4)
        : Colors.transparent;

    return InkWell(
      onTap: onDetails,
      child: Container(
        decoration: BoxDecoration(
          color: rowBg,
          border: Border(
            bottom: BorderSide(color: context.colors.divider, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Row(children: [
          SizedBox(
            width: 72,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                transaction.type,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: typeColor),
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              DateFormatUtils.formatDate(transaction.date),
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              companyName,
              style: TextStyle(fontSize: 12, color: context.colors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              transaction.description,
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              '${NumberFormatUtils.formatAmount(transaction.amount)} $currencySymbol',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: amountColor),
            ),
          ),
          SizedBox(
            width: 120,
            child: Text(
              NumberFormatUtils.formatAmount(cumulativeBalance),
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: cumColor),
            ),
          ),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    color: Colors.teal,
                    onPressed: onDetails,
                    tooltip: 'تفاصيل',
                  ),
                ),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    color: AppColors.primary,
                    onPressed: onEdit,
                    tooltip: 'تعديل',
                  ),
                ),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    color: AppColors.expenseRed,
                    onPressed: onDelete,
                    tooltip: 'حذف',
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Transaction Details Dialog ───────────────────────────────────────────────

class _TransactionDetailsDialog extends StatelessWidget {
  final TransactionEntity transaction;
  final String companyName;
  final String accountName;
  final String currencyName;
  final String currencySymbol;
  final String categoryName;
  final double cumulativeBalance;

  const _TransactionDetailsDialog({
    required this.transaction,
    required this.companyName,
    required this.accountName,
    required this.currencyName,
    required this.currencySymbol,
    required this.categoryName,
    required this.cumulativeBalance,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'دخل';
    final typeColor = isIncome ? AppColors.incomeGreen : AppColors.expenseRed;
    final cumColor = cumulativeBalance >= 0 ? AppColors.incomeGreen : AppColors.expenseRed;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              width: double.infinity,
              color: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              child: Row(children: [
                const Icon(Icons.receipt_long, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${NumberFormatUtils.formatAmount(transaction.amount)} $currencySymbol',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormatUtils.formatDate(transaction.date),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                      ]),
                ),
              ]),
            ),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _TxDetailRow(
                        icon: Icons.calendar_today,
                        label: 'التاريخ',
                        value: DateFormatUtils.formatDate(transaction.date)),
                    _TxDetailRow(
                        icon: Icons.business,
                        label: 'الشركة',
                        value: companyName),
                    _TxDetailRow(
                        icon: Icons.account_balance,
                        label: 'الحساب',
                        value: accountName),
                    _TxDetailRow(
                        icon: Icons.category_outlined,
                        label: 'الفئة',
                        value: categoryName),
                    _TxDetailRow(
                        icon: Icons.monetization_on_outlined,
                        label: 'العملة',
                        value: '$currencyName ($currencySymbol)'),
                    _TxDetailRowWidget(
                      icon: Icons.swap_vert,
                      label: 'النوع',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: typeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: typeColor),
                        ),
                        child: Text(
                          transaction.type,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: typeColor),
                        ),
                      ),
                    ),
                    _TxDetailRow(
                        icon: Icons.attach_money,
                        label: 'المبلغ',
                        value: NumberFormatUtils.formatAmount(transaction.amount)),
                    _TxDetailRow(
                        icon: Icons.notes,
                        label: 'البيان',
                        value: transaction.description),
                    if (transaction.note.isNotEmpty)
                      _TxDetailRow(
                          icon: Icons.comment_outlined,
                          label: 'ملاحظة',
                          value: transaction.note),
                    _TxDetailRowWidget(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'الرصيد التراكمي',
                      child: Text(
                        NumberFormatUtils.formatAmount(cumulativeBalance),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: cumColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Close button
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

// ─── Shared detail row helpers (transactions) ─────────────────────────────────

class _TxDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _TxDetailRow(
      {required this.icon, required this.label, required this.value});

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
              style: TextStyle(
                  fontSize: 13, color: context.colors.textSecondary)),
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

class _TxDetailRowWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;

  const _TxDetailRowWidget(
      {required this.icon, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Icon(icon, size: 16, color: context.colors.textSecondary),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          child: Text(label,
              style: TextStyle(
                  fontSize: 13, color: context.colors.textSecondary)),
        ),
        child,
      ]),
    );
  }
}
