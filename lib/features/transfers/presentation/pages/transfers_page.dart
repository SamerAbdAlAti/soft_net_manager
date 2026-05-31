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
    context.read<TransfersCubit>().load(
      from: _from, to: _to, companyId: _companyId, accountId: _accountId,
      status: _status, searchText: _searchCtrl.text.isEmpty ? null : _searchCtrl.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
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
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 12,
                columns: const [
                  DataColumn(label: Text('التاريخ/الوقت')),
                  DataColumn(label: Text('من')),
                  DataColumn(label: Text('قيمة الحوالة'), numeric: true),
                  DataColumn(label: Text('العملة')),
                  DataColumn(label: Text('الحساب')),
                  DataColumn(label: Text('البيان')),
                  DataColumn(label: Text('وذلك عن')),
                  DataColumn(label: Text('الحالة')),
                  DataColumn(label: Text('الصورة')),
                  DataColumn(label: Text('إجراءات')),
                ],
                rows: items.map((t) {
                  final company = loaded?.companies.where((c) => c.id == t.fromCompanyId).firstOrNull;
                  final account = loaded?.accounts.where((a) => a.id == t.accountId).firstOrNull;
                  final currency = loaded?.currencies.where((c) => c.id == t.currencyId).firstOrNull;
                  return DataRow(cells: [
                    DataCell(Text(DateFormatUtils.formatDateTime(t.dateTime), style: const TextStyle(fontSize: 12))),
                    DataCell(Text(company?.name ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(NumberFormatUtils.formatAmount(t.amount), style: const TextStyle(fontSize: 12))),
                    DataCell(Text(currency?.symbol ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(account?.name ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(SizedBox(width: 100, child: Text(t.description, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                    DataCell(SizedBox(width: 100, child: Text(t.purpose, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                    DataCell(DropdownButton<String>(
                      value: t.status,
                      isDense: true,
                      underline: const SizedBox(),
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600,
                        color: t.status == AppConstants.statusConfirmed ? AppColors.incomeGreen : AppColors.pendingOrange,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'لم يتم التحويل', child: Text('لم يتم التحويل')),
                        DropdownMenuItem(value: 'تم التحويل', child: Text('تم التحويل')),
                      ],
                      onChanged: (v) {
                        if (v != null) context.read<TransfersCubit>().changeStatus(t.id, v);
                      },
                    )),
                    DataCell(ImageThumbnail(filePath: t.imageFilePath)),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit, size: 16), color: AppColors.primary,
                          onPressed: () => _showDialog(context, t, lookups)),
                      IconButton(icon: const Icon(Icons.delete, size: 16), color: AppColors.expenseRed,
                          onPressed: () async {
                            if (await showConfirmDialog(context)) {
                              if (context.mounted) context.read<TransfersCubit>().delete(t.id);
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
