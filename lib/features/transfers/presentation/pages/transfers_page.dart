import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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
import '../../../../shared/widgets/image_viewer_widget.dart';
import '../../domain/entities/transfer_entity.dart';
import '../cubit/transfers_cubit.dart';

class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});
  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  late DateTime _from;
  late DateTime _to;
  int? _companyId;
  int? _accountId;
  String? _status;
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  int _displayCount = AppConstants.pageSize;

  @override
  void initState() {
    super.initState();
    final range = context.read<DateRangeCubit>().state;
    _from = range.from;
    _to = range.to;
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
    context.read<TransfersCubit>().load(
      from: _from, to: _to, companyId: _companyId, accountId: _accountId,
      status: _status, searchText: _searchCtrl.text.isEmpty ? null : _searchCtrl.text,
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
          appBar: AppBar(title: const Text('التحويلات')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showDialog(ctx, null, lookups),
            icon: const Icon(Icons.add), label: const Text('إضافة تحويل'),
          ),
          body: Column(children: [
            _buildFilters(ctx, lookups),
            Expanded(child: _buildTable(ctx, lookups)),
          ]),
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
        child: Column(children: [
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
            Expanded(child: DropdownButtonFormField<String?>(
              initialValue: _status, isDense: true,
              decoration: const InputDecoration(labelText: 'الحالة', isDense: true),
              items: const [
                DropdownMenuItem(value: null, child: Text('الكل')),
                DropdownMenuItem(value: 'لم يتم التحويل', child: Text('لم يتم التحويل')),
                DropdownMenuItem(value: 'تم التحويل', child: Text('تم التحويل')),
              ],
              onChanged: (v) { setState(() => _status = v); _load(); },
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
    return BlocBuilder<TransfersCubit, TransfersState>(
      builder: (context, state) {
        if (state is TransfersLoading) return const Center(child: CircularProgressIndicator());
        if (state is TransfersError) return Center(child: Text('خطأ: ${state.message}'));
        if (state is! TransfersLoaded || state.items.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.swap_horiz, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text('لا توجد تحويلات', style: TextStyle(color: context.colors.textSecondary)),
          ]));
        }
        final loaded = lookups is LookupsLoaded ? lookups : null;
        final items = state.items.take(_displayCount).toList();

        return SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(children: [
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                const _TransferTableHeader(),
                ...List.generate(items.length, (i) {
                  final t = items[i];
                  final company = loaded?.companies.where((c) => c.id == t.fromCompanyId).firstOrNull;
                  final account = loaded?.accounts.where((a) => a.id == t.accountId).firstOrNull;
                  final currency = loaded?.currencies.where((c) => c.id == t.currencyId).firstOrNull;
                  return _TransferRow(
                    transfer: t,
                    companyName: company?.name ?? '—',
                    accountName: account?.name ?? '—',
                    currencySymbol: currency?.symbol ?? '—',
                    isEven: i.isEven,
                    onEdit: () => _showDialog(context, t, lookups),
                    onDelete: () async {
                      if (await showConfirmDialog(context)) {
                        if (context.mounted) context.read<TransfersCubit>().delete(t.id);
                      }
                    },
                    onStatusChanged: (v) {
                      if (v != null) context.read<TransfersCubit>().changeStatus(t.id, v);
                    },
                    onDetails: () => showDialog(
                      context: context,
                      builder: (_) => _TransferDetailsDialog(
                        transfer: t,
                        companyName: company?.name ?? '—',
                        accountName: account?.name ?? '—',
                        currencyName: currency?.name ?? '—',
                        currencySymbol: currency?.symbol ?? '—',
                      ),
                    ),
                  );
                }),
              ]),
            ),
            if (_displayCount < state.items.length)
              const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
          ]),
        );
      },
    );
  }

  void _showDialog(BuildContext ctx, TransferEntity? transfer, LookupsState lookups) {
    showDialog(
      context: ctx,
      builder: (_) => _TransferDialog(
        transfer: transfer,
        loaded: lookups is LookupsLoaded ? lookups : null,
        onSave: (t) => transfer == null
            ? ctx.read<TransfersCubit>().add(t)
            : ctx.read<TransfersCubit>().update(t),
      ),
    );
  }
}

class _TransferDialog extends StatefulWidget {
  final TransferEntity? transfer;
  final LookupsLoaded? loaded;
  final ValueChanged<TransferEntity> onSave;
  const _TransferDialog({this.transfer, this.loaded, required this.onSave});
  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  int? _companyId, _accountId, _currencyId;
  String _status = 'لم يتم التحويل';
  String _imagePath = '';
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _purposeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final t = widget.transfer;
    _date = t?.dateTime ?? DateTime.now();
    _companyId = t?.fromCompanyId == 0 ? null : t?.fromCompanyId;
    _accountId = t?.accountId == 0 ? null : t?.accountId;
    _currencyId = t?.currencyId == 0 ? null : t?.currencyId;
    _status = t?.status ?? 'لم يتم التحويل';
    _imagePath = t?.imageFilePath ?? '';
    _amountCtrl.text = t != null ? t.amount.toStringAsFixed(2) : '';
    _descCtrl.text = t?.description ?? '';
    _purposeCtrl.text = t?.purpose ?? '';
    _notesCtrl.text = t?.notes ?? '';
    if (_currencyId == null) {
      final shekel = widget.loaded?.activeCurrencies.where((c) => c.name == 'شيكل').firstOrNull;
      _currencyId = shekel?.id ?? widget.loaded?.activeCurrencies.firstOrNull?.id;
    }
    if (_companyId == null) _companyId = widget.loaded?.activeCompanies.firstOrNull?.id;
    if (_accountId == null) _accountId = widget.loaded?.activeAccounts.firstOrNull?.id;
  }

  @override
  void dispose() { _amountCtrl.dispose(); _descCtrl.dispose(); _purposeCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }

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
      title: Text(widget.transfer == null ? 'إضافة تحويل' : 'تعديل تحويل'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DateField(label: 'التاريخ', value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: DropdownField<int?>(
                  label: 'من شركة', value: _companyId,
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
                Expanded(child: AmountField(label: 'قيمة الحوالة', controller: _amountCtrl)),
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
              TextFormField(controller: _purposeCtrl, decoration: const InputDecoration(labelText: 'وذلك عن')),
              const SizedBox(height: 12),
              DropdownField<String>(
                label: 'الحالة', value: _status,
                items: const [
                  DropdownMenuItem(value: 'لم يتم التحويل', child: Text('لم يتم التحويل')),
                  DropdownMenuItem(value: 'تم التحويل', child: Text('تم التحويل')),
                ],
                onChanged: (v) => setState(() => _status = v ?? 'لم يتم التحويل'),
              ),
              const SizedBox(height: 12),
              TextFormField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'ملاحظات'), maxLines: 2),
              const SizedBox(height: 12),
              Row(children: [
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.attach_file, size: 16),
                  label: const Text('صورة'),
                ),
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
            widget.onSave(TransferEntity(
              id: widget.transfer?.id ?? 0,
              dateTime: _date,
              fromCompanyId: _companyId!,
              amount: double.parse(_amountCtrl.text),
              currencyId: _currencyId!,
              accountId: _accountId!,
              description: _descCtrl.text,
              purpose: _purposeCtrl.text,
              notes: _notesCtrl.text,
              status: _status,
              imageFilePath: _imagePath,
            ));
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}

// ─── Transfer Table Header ────────────────────────────────────────────────────

class _TransferTableHeader extends StatelessWidget {
  const _TransferTableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.headerBg,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(children: [
        SizedBox(
          width: 110,
          child: Text('التاريخ/الوقت',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        Expanded(
          flex: 2,
          child: Text('من',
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
          width: 130,
          child: Text('المبلغ',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
        ),
        SizedBox(
          width: 145,
          child: Text('الحالة',
              textAlign: TextAlign.center,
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

// ─── Transfer Row ─────────────────────────────────────────────────────────────

class _TransferRow extends StatelessWidget {
  final TransferEntity transfer;
  final String companyName;
  final String accountName;
  final String currencySymbol;
  final bool isEven;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback onDetails;

  const _TransferRow({
    required this.transfer,
    required this.companyName,
    required this.accountName,
    required this.currencySymbol,
    required this.isEven,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isConfirmed = transfer.status == AppConstants.statusConfirmed;
    final statusColor = isConfirmed ? AppColors.incomeGreen : AppColors.pendingOrange;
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
            width: 110,
            child: Text(
              DateFormatUtils.formatDateTime(transfer.dateTime),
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
              transfer.description,
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 130,
            child: Text(
              '${NumberFormatUtils.formatAmount(transfer.amount)} $currencySymbol',
              textAlign: TextAlign.end,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.incomeGreen),
            ),
          ),
          SizedBox(
            width: 145,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: statusColor, width: 1.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(focusColor: Colors.transparent),
                  child: DropdownButton<String>(
                    value: transfer.status,
                    isDense: true,
                    underline: const SizedBox(),
                    borderRadius: BorderRadius.circular(6),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'لم يتم التحويل', child: Text('لم يتم التحويل')),
                      DropdownMenuItem(
                          value: 'تم التحويل', child: Text('تم التحويل')),
                    ],
                    onChanged: onStatusChanged,
                  ),
                ),
              ),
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

// ─── Transfer Details Dialog ──────────────────────────────────────────────────

class _TransferDetailsDialog extends StatelessWidget {
  final TransferEntity transfer;
  final String companyName;
  final String accountName;
  final String currencyName;
  final String currencySymbol;

  const _TransferDetailsDialog({
    required this.transfer,
    required this.companyName,
    required this.accountName,
    required this.currencyName,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final isConfirmed = transfer.status == AppConstants.statusConfirmed;
    final statusColor = isConfirmed ? AppColors.incomeGreen : AppColors.pendingOrange;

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
                const Icon(Icons.swap_horiz, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      '${NumberFormatUtils.formatAmount(transfer.amount)} $currencySymbol',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormatUtils.formatDateTime(transfer.dateTime),
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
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
                    _DetailRow(
                        icon: Icons.calendar_today,
                        label: 'التاريخ/الوقت',
                        value: DateFormatUtils.formatDateTime(transfer.dateTime)),
                    _DetailRow(
                        icon: Icons.business,
                        label: 'الشركة',
                        value: companyName),
                    _DetailRow(
                        icon: Icons.account_balance,
                        label: 'الحساب',
                        value: accountName),
                    _DetailRow(
                        icon: Icons.monetization_on_outlined,
                        label: 'العملة',
                        value: '$currencyName ($currencySymbol)'),
                    _DetailRow(
                        icon: Icons.attach_money,
                        label: 'المبلغ',
                        value: NumberFormatUtils.formatAmount(transfer.amount)),
                    _DetailRow(
                        icon: Icons.notes,
                        label: 'البيان',
                        value: transfer.description),
                    if (transfer.purpose.isNotEmpty)
                      _DetailRow(
                          icon: Icons.info_outline,
                          label: 'وذلك عن',
                          value: transfer.purpose),
                    if (transfer.notes.isNotEmpty)
                      _DetailRow(
                          icon: Icons.comment_outlined,
                          label: 'الملاحظات',
                          value: transfer.notes),
                    _DetailRowWidget(
                      icon: Icons.check_circle_outline,
                      label: 'الحالة',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: statusColor),
                        ),
                        child: Text(
                          transfer.status,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: statusColor),
                        ),
                      ),
                    ),
                    if (transfer.imageFilePath.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ImageThumbnail(filePath: transfer.imageFilePath, size: 80),
                    ],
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

// ─── Shared detail row helpers ────────────────────────────────────────────────

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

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

class _DetailRowWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;

  const _DetailRowWidget(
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
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
        ),
        child,
      ]),
    );
  }
}
