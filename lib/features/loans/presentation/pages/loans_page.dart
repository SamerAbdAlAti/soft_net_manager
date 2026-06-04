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
import '../../../../shared/widgets/responsive_summary_row.dart';
import '../../../../shared/widgets/summary_card_widget.dart';
import '../../domain/entities/loan_entry_entity.dart';
import '../../domain/entities/partner_entity.dart';
import '../cubit/loans_cubit.dart';

class LoansPage extends StatefulWidget {
  const LoansPage({super.key});
  @override
  State<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends State<LoansPage> {
  // Date filter is optional — null means "all dates"
  bool      _dateFilterEnabled = false;
  DateTime  _from = DateFormatUtils.startOfCurrentMonth;
  DateTime  _to   = DateFormatUtils.today;
  int? _partnerId;
  int? _companyId;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _displayCount = AppConstants.pageSize;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 200) {
        setState(() => _displayCount += AppConstants.pageSize);
      }
    });
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _load() {
    _displayCount = AppConstants.pageSize;
    context.read<LoansCubit>().load(
      from: _dateFilterEnabled ? _from : null,
      to:   _dateFilterEnabled ? _to   : null,
      partnerId: _partnerId,
      companyId: _companyId,
      searchText: _searchCtrl.text.isEmpty ? null : _searchCtrl.text,
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LookupsCubit>()..loadAll(),
      child: Builder(builder: (ctx) {
        final lookups = ctx.watch<LookupsCubit>().state;
        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة السلف والديون'),
          ),
          floatingActionButton: BlocBuilder<LoansCubit, LoansState>(
            builder: (_, state) {
              final partners = state is LoansLoaded ? state.partners : <PartnerEntity>[];
              return FloatingActionButton.extended(
                onPressed: () => _showEntryDialog(ctx, null, lookups, partners),
                icon: const Icon(Icons.add),
                label: const Text('إضافة قيد'),
              );
            },
          ),
          body: Column(children: [
            _buildFilters(ctx, lookups),
            Expanded(child: _buildBody(ctx, lookups)),
          ]),
        );
      }),
    );
  }

  Widget _buildFilters(BuildContext ctx, LookupsState lookups) {
    final loaded = lookups is LookupsLoaded ? lookups : null;
    return BlocBuilder<LoansCubit, LoansState>(
      builder: (_, state) {
        final partners = state is LoansLoaded ? state.partners : <PartnerEntity>[];
        return Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              // ── Optional date filter ───────────────────────────────────
              Row(children: [
                const Icon(Icons.date_range, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text('فلتر التاريخ:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                Switch(
                  value: _dateFilterEnabled,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) { setState(() => _dateFilterEnabled = v); _load(); },
                ),
                if (_dateFilterEnabled) ...[
                  const SizedBox(width: 8),
                  _DateFilterButton(
                    label: 'من: ${_fmtDate(_from)}',
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: _from,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                        locale: const Locale('ar'),
                      );
                      if (picked != null) { setState(() => _from = picked); _load(); }
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('—', style: TextStyle(color: context.colors.textSecondary)),
                  ),
                  _DateFilterButton(
                    label: 'إلى: ${_fmtDate(_to)}',
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: _to,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                        locale: const Locale('ar'),
                      );
                      if (picked != null) { setState(() => _to = picked); _load(); }
                    },
                  ),
                ] else
                  Text('كل التواريخ',
                      style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: DropdownButtonFormField<int?>(
                  initialValue: _partnerId, isDense: true,
                  decoration: const InputDecoration(labelText: 'الشريك', isDense: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('الكل')),
                    ...partners.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))),
                  ],
                  onChanged: (v) { setState(() => _partnerId = v); _load(); },
                )),
                const SizedBox(width: 8),
                Expanded(child: DropdownButtonFormField<int?>(
                  initialValue: _companyId, isDense: true,
                  decoration: const InputDecoration(labelText: 'الشركة', isDense: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('الكل')),
                    ...(loaded?.activeCompanies ?? [])
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))),
                  ],
                  onChanged: (v) { setState(() => _companyId = v); _load(); },
                )),
                const SizedBox(width: 8),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'بحث', prefixIcon: Icon(Icons.search, size: 18), isDense: true),
                    onChanged: (_) => _load(),
                  ),
                ),
              ]),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext ctx, LookupsState lookups) {
    return BlocBuilder<LoansCubit, LoansState>(
      builder: (context, state) {
        if (state is LoansLoading) return const Center(child: CircularProgressIndicator());
        if (state is LoansError) return Center(child: Text('خطأ: ${state.message}'));
        if (state is! LoansLoaded) return const SizedBox();

        final loaded = lookups is LookupsLoaded ? lookups : null;

        return SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Summary cards
            ResponsiveSummaryRow(cards: [
              SummaryCard(title: 'إجمالي السلف (الفترة)',
                value: NumberFormatUtils.formatAmount(state.totalLoaned),
                icon: Icons.arrow_upward, color: AppColors.expenseRed),
              SummaryCard(title: 'إجمالي السداد (الفترة)',
                value: NumberFormatUtils.formatAmount(state.totalRepaid),
                icon: Icons.arrow_downward, color: AppColors.incomeGreen),
              SummaryCard(title: 'الرصيد المتبقي الكلي',
                value: NumberFormatUtils.formatAmount(state.outstanding),
                icon: Icons.account_balance_wallet,
                color: state.outstanding > 0 ? AppColors.pendingOrange : AppColors.incomeGreen),
            ]),
            const SizedBox(height: 20),

            // Partner balances
            if (state.partnerBalances.isNotEmpty) ...[
              const Text('أرصدة الشركاء',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(2),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                      3: FlexColumnWidth(1),
                    },
                    children: [
                      _tableHeader(context, ['الشريك', 'السلف', 'السداد', 'الرصيد']),
                      ...state.partnerBalances.map((b) => _tableRow(context, [
                            b.partnerName,
                            NumberFormatUtils.formatAmount(b.loaned),
                            NumberFormatUtils.formatAmount(b.repaid),
                            NumberFormatUtils.formatAmount(b.balance),
                          ], balanceColor: b.balance > 0 ? AppColors.expenseRed : AppColors.incomeGreen)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Entries table
            const Text('سجل القيود',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 8),
            if (state.entries.isEmpty)
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.money_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text('لا توجد قيود', style: TextStyle(color: context.colors.textSecondary)),
                ]),
              )
            else ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 12,
                  columns: const [
                    DataColumn(label: Text('التاريخ')),
                    DataColumn(label: Text('النوع')),
                    DataColumn(label: Text('الشريك / الطرف')),
                    DataColumn(label: Text('الشركة')),
                    DataColumn(label: Text('المبلغ'), numeric: true),
                    DataColumn(label: Text('العملة')),
                    DataColumn(label: Text('البيان')),
                    DataColumn(label: Text('ملاحظة')),
                    DataColumn(label: Text('إجراءات')),
                  ],
                  rows: state.entries.take(_displayCount).map((e) {
                    final partner = state.partners.where((p) => p.id == e.partnerId).firstOrNull;
                    final company = loaded?.companies.where((c) => c.id == e.companyId).firstOrNull;
                    final currency = loaded?.currencies.where((c) => c.id == e.currencyId).firstOrNull;
                    final isLoan = e.entryType == 'سلفة';
                    return DataRow(cells: [
                      DataCell(Text(DateFormatUtils.formatDate(e.date),
                          style: const TextStyle(fontSize: 12))),
                      DataCell(Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isLoan ? AppColors.expenseRed : AppColors.incomeGreen).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(e.entryType,
                            style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold,
                              color: isLoan ? AppColors.expenseRed : AppColors.incomeGreen,
                            )),
                      )),
                      DataCell(e.isExternal
                          ? Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.person_outline, size: 13, color: Colors.orange),
                              const SizedBox(width: 4),
                              Text(e.externalName, style: const TextStyle(fontSize: 12, color: Colors.orange)),
                            ])
                          : Text(partner?.name ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(Text(
                        NumberFormatUtils.formatAmount(e.amount),
                        style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: isLoan ? AppColors.expenseRed : AppColors.incomeGreen,
                        ),
                      )),
                      DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                      DataCell(SizedBox(width: 120,
                          child: Text(e.description, style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis))),
                      DataCell(SizedBox(width: 100,
                          child: Text(e.note, style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis))),
                      DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 16),
                          color: AppColors.primary,
                          onPressed: () =>
                              _showEntryDialog(context, e, lookups, state.partners),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 16),
                          color: AppColors.expenseRed,
                          onPressed: () async {
                            if (await showConfirmDialog(context)) {
                              if (context.mounted) context.read<LoansCubit>().deleteEntry(e.id);
                            }
                          },
                        ),
                      ])),
                    ]);
                  }).toList(),
                ),
              ),
              if (_displayCount < state.entries.length)
                const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
            ],
            const SizedBox(height: 24),
          ]),
        );
      },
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

  TableRow _tableRow(BuildContext context, List<String> values, {Color? balanceColor}) {
    return TableRow(
      children: values.asMap().entries.map((e) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(e.value, style: TextStyle(
          fontSize: 13,
          color: (balanceColor != null && e.key == values.length - 1)
              ? balanceColor
              : context.colors.textPrimary,
          fontWeight: (balanceColor != null && e.key == values.length - 1)
              ? FontWeight.bold
              : FontWeight.normal,
        )),
      )).toList(),
    );
  }

  void _showEntryDialog(
    BuildContext ctx,
    LoanEntryEntity? entry,
    LookupsState lookups,
    List<PartnerEntity> partners,
  ) {
    showDialog(
      context: ctx,
      builder: (_) => _LoanEntryDialog(
        entry: entry,
        loaded: lookups is LookupsLoaded ? lookups : null,
        partners: partners,
        onSave: (e) => entry == null
            ? ctx.read<LoansCubit>().addEntry(e)
            : ctx.read<LoansCubit>().updateEntry(e),
      ),
    );
  }

}

// ─── Date filter button ───────────────────────────────────────────────────────

class _DateFilterButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DateFilterButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(6),
            color: AppColors.primary.withValues(alpha: 0.05),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }
}

// ─── Loan Entry Dialog ────────────────────────────────────────────────────────

class _LoanEntryDialog extends StatefulWidget {
  final LoanEntryEntity? entry;
  final LookupsLoaded? loaded;
  final List<PartnerEntity> partners;
  final ValueChanged<LoanEntryEntity> onSave;

  const _LoanEntryDialog({
    this.entry, this.loaded, required this.partners, required this.onSave});

  @override
  State<_LoanEntryDialog> createState() => _LoanEntryDialogState();
}

class _LoanEntryDialogState extends State<_LoanEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  int? _partnerId, _companyId, _currencyId;
  String _entryType = 'سلفة';
  bool _isExternal = false;
  final _amountCtrl      = TextEditingController();
  final _descCtrl        = TextEditingController();
  final _noteCtrl        = TextEditingController();
  final _externalCtrl    = TextEditingController();

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _date      = e?.date      ?? DateTime.now();
    _entryType = e?.entryType ?? 'سلفة';
    _isExternal = e?.isExternal ?? false;
    _partnerId  = e?.partnerId == 0 ? null : e?.partnerId;
    _companyId  = e?.companyId == 0 ? null : e?.companyId;
    _currencyId = e?.currencyId == 0 ? null : e?.currencyId;
    _amountCtrl.text   = e != null ? e.amount.toStringAsFixed(2) : '';
    _descCtrl.text     = e?.description ?? '';
    _noteCtrl.text     = e?.note ?? '';
    _externalCtrl.text = e?.externalName ?? '';

    if (!_isExternal && _partnerId == null) {
      _partnerId = widget.partners.firstOrNull?.id;
    }
    if (_companyId == null) _companyId = widget.loaded?.activeCompanies.firstOrNull?.id;
    if (_currencyId == null) {
      final shekel = widget.loaded?.activeCurrencies.where((c) => c.name == 'شيكل').firstOrNull;
      _currencyId = shekel?.id ?? widget.loaded?.activeCurrencies.firstOrNull?.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _noteCtrl.dispose();
    _externalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final externalLabel = _entryType == 'سلفة' ? 'اسم المدين (الطرف الخارجي)' : 'اسم الدائن (الطرف الخارجي)';

    return AlertDialog(
      title: Text(widget.entry == null ? 'إضافة قيد' : 'تعديل قيد'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // ── Entry type: سلفة / سداد ────────────────────────────────
              Row(children: [
                Expanded(
                  child: _TypeButton(
                    label: 'سلفة', icon: Icons.arrow_upward,
                    selected: _entryType == 'سلفة',
                    color: AppColors.expenseRed,
                    onTap: () => setState(() => _entryType = 'سلفة'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeButton(
                    label: 'سداد', icon: Icons.arrow_downward,
                    selected: _entryType == 'سداد',
                    color: AppColors.incomeGreen,
                    onTap: () => setState(() => _entryType = 'سداد'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),

              // ── Source: شريك / أخرى ───────────────────────────────────
              Row(children: [
                Expanded(
                  child: _TypeButton(
                    label: 'شريك', icon: Icons.people,
                    selected: !_isExternal,
                    color: AppColors.primary,
                    onTap: () => setState(() => _isExternal = false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeButton(
                    label: 'أخرى', icon: Icons.person_outline,
                    selected: _isExternal,
                    color: Colors.orange,
                    onTap: () => setState(() => _isExternal = true),
                  ),
                ),
              ]),
              const SizedBox(height: 16),

              DateField(label: 'التاريخ', value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 12),

              // Partner dropdown OR external name field
              if (!_isExternal)
                DropdownField<int?>(
                  label: 'الشريك', value: _partnerId,
                  items: widget.partners
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _partnerId = v),
                  validator: (v) => v == null ? 'مطلوب' : null,
                )
              else
                TextFormField(
                  controller: _externalCtrl,
                  decoration: InputDecoration(
                    labelText: externalLabel,
                    prefixIcon: const Icon(Icons.person_outline, size: 18),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                ),
              const SizedBox(height: 12),

              DropdownField<int?>(
                label: 'الشركة', value: _companyId,
                items: (widget.loaded?.activeCompanies ?? [])
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) => setState(() => _companyId = v),
                validator: (v) => v == null ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: AmountField(label: 'المبلغ', controller: _amountCtrl)),
                const SizedBox(width: 12),
                Expanded(child: DropdownField<int?>(
                  label: 'العملة', value: _currencyId,
                  items: (widget.loaded?.activeCurrencies ?? [])
                      .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} ${c.symbol}')))
                      .toList(),
                  onChanged: (v) => setState(() => _currencyId = v),
                  validator: (v) => v == null ? 'مطلوب' : null,
                )),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'البيان'),
                validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'ملاحظة')),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            widget.onSave(LoanEntryEntity(
              id: widget.entry?.id ?? 0,
              partnerId: _isExternal ? 0 : (_partnerId ?? 0),
              companyId: _companyId!,
              currencyId: _currencyId!,
              amount: double.parse(_amountCtrl.text),
              date: _date,
              entryType: _entryType,
              description: _descCtrl.text,
              note: _noteCtrl.text,
              externalName: _isExternal ? _externalCtrl.text.trim() : '',
            ));
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label, required this.icon,
    required this.selected, required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          border: Border.all(color: selected ? color : Colors.grey.shade400, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: selected ? color : Colors.grey, size: 18),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(
            color: selected ? color : Colors.grey,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          )),
        ]),
      ),
    );
  }
}

// ─── Partners Manager Dialog ──────────────────────────────────────────────────

class _PartnersManagerDialog extends StatefulWidget {
  final List<PartnerEntity> partners;
  final ValueChanged<PartnerEntity> onSave;
  final ValueChanged<int> onDelete;

  const _PartnersManagerDialog({
    required this.partners, required this.onSave, required this.onDelete});

  @override
  State<_PartnersManagerDialog> createState() => _PartnersManagerDialogState();
}

class _PartnersManagerDialogState extends State<_PartnersManagerDialog> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _percentCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  PartnerEntity? _editing;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _percentCtrl.dispose();
    super.dispose();
  }

  void _startEdit(PartnerEntity p) {
    setState(() {
      _editing = p;
      _nameCtrl.text = p.name;
      _phoneCtrl.text = p.phone;
      _percentCtrl.text = p.sharePercentage > 0 ? p.sharePercentage.toStringAsFixed(2) : '';
    });
  }

  void _clearEdit() {
    setState(() {
      _editing = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _percentCtrl.clear();
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSave(PartnerEntity(
      id: _editing?.id ?? 0,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      sharePercentage: double.tryParse(_percentCtrl.text) ?? 0,
    ));
    _clearEdit();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إدارة الشركاء'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Form(
            key: _formKey,
            child: Row(children: [
              Expanded(child: TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم الشريك', isDense: true),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
              )),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(labelText: 'الهاتف', isDense: true),
              )),
              const SizedBox(width: 8),
              SizedBox(
                width: 100,
                child: TextFormField(
                  controller: _percentCtrl,
                  decoration: const InputDecoration(
                    labelText: 'النسبة %', isDense: true, suffixText: '%'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.isEmpty) return null;
                    final n = double.tryParse(v);
                    if (n == null || n < 0 || n > 100) return '0–100';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(onPressed: _save,
                  child: Text(_editing == null ? 'إضافة' : 'تحديث')),
              if (_editing != null) ...[
                const SizedBox(width: 4),
                TextButton(onPressed: _clearEdit, child: const Text('إلغاء')),
              ],
            ]),
          ),
          const SizedBox(height: 16),
          if (widget.partners.isEmpty)
            const Text('لا يوجد شركاء مسجلون', style: TextStyle(color: Colors.grey))
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.partners.length,
                itemBuilder: (_, i) {
                  final p = widget.partners[i];
                  return ListTile(
                    dense: true,
                    title: Text(p.name),
                    subtitle: Text([
                      if (p.phone.isNotEmpty) p.phone,
                      if (p.sharePercentage > 0) '${p.sharePercentage.toStringAsFixed(1)}%',
                    ].join('  •  ')),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 16),
                        color: AppColors.primary,
                        onPressed: () => _startEdit(p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 16),
                        color: AppColors.expenseRed,
                        onPressed: () async {
                          if (await showConfirmDialog(context)) {
                            widget.onDelete(p.id);
                          }
                        },
                      ),
                    ]),
                  );
                },
              ),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
      ],
    );
  }
}
