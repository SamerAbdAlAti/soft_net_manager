import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/seeding/excel_data_seeder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../features/backup/presentation/cubit/backup_cubit.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/company.dart';
import '../../domain/entities/currency.dart';
import '../cubit/lookups_cubit.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    context.read<LookupsCubit>().loadAll();
    context.read<BackupCubit>().loadLastBackup();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'القوائم المرجعية'),
            Tab(icon: Icon(Icons.backup), text: 'النسخ الاحتياطي'),
            Tab(icon: Icon(Icons.upload_file), text: 'استيراد البيانات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _LookupsTab(),
          _BackupTab(),
          _ImportTab(),
        ],
      ),
    );
  }
}

// ─── Lookups Tab ──────────────────────────────────────────────────────────────

class _LookupsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LookupsCubit, LookupsState>(
      builder: (ctx, state) {
        if (state is LookupsLoading) return const Center(child: CircularProgressIndicator());
        if (state is LookupsError) return Center(child: Text('خطأ: ${state.message}'));
        if (state is! LookupsLoaded) return const SizedBox();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _LookupSection<Company>(
              title: 'الشركات',
              items: state.companies,
              getName: (c) => c.name,
              isActive: (c) => c.isActive,
              getId: (c) => c.id,
              onAdd: (name) => ctx.read<LookupsCubit>().addCompanyItem(name),
              onEdit: (c, name) => ctx.read<LookupsCubit>().updateCompanyItem(c.copyWith(name: name)),
              onToggle: (c) => ctx.read<LookupsCubit>().updateCompanyItem(c.copyWith(isActive: !c.isActive)),
            )),
            const SizedBox(width: 16),
            Expanded(child: _LookupSection<Account>(
              title: 'الحسابات',
              items: state.accounts,
              getName: (a) => a.name,
              isActive: (a) => a.isActive,
              getId: (a) => a.id,
              onAdd: (name) => ctx.read<LookupsCubit>().addAccountItem(name),
              onEdit: (a, name) => ctx.read<LookupsCubit>().updateAccountItem(a.copyWith(name: name)),
              onToggle: (a) => ctx.read<LookupsCubit>().updateAccountItem(a.copyWith(isActive: !a.isActive)),
            )),
            const SizedBox(width: 16),
            Expanded(child: _CurrencySection(state: state)),
            const SizedBox(width: 16),
            Expanded(child: _LookupSection<Category>(
              title: 'الفئات',
              items: state.categories,
              getName: (c) => c.name,
              isActive: (c) => c.isActive,
              getId: (c) => c.id,
              onAdd: (name) => ctx.read<LookupsCubit>().addCategoryItem(name),
              onEdit: (c, name) => ctx.read<LookupsCubit>().updateCategoryItem(c.copyWith(name: name)),
              onToggle: (c) => ctx.read<LookupsCubit>().updateCategoryItem(c.copyWith(isActive: !c.isActive)),
            )),
          ]),
        );
      },
    );
  }
}

class _LookupSection<T> extends StatelessWidget {
  final String title;
  final List<T> items;
  final String Function(T) getName;
  final bool Function(T) isActive;
  final int Function(T) getId;
  final Future<void> Function(String) onAdd;
  final Future<void> Function(T, String) onEdit;
  final Future<void> Function(T) onToggle;

  const _LookupSection({
    required this.title, required this.items,
    required this.getName, required this.isActive, required this.getId,
    required this.onAdd, required this.onEdit, required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
            IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.primary),
              onPressed: () => _showAddDialog(context),
            ),
          ]),
          const Divider(),
          ...items.map((item) => ListTile(
            dense: true,
            leading: Icon(isActive(item) ? Icons.check_circle : Icons.cancel,
              color: isActive(item) ? AppColors.incomeGreen : Colors.grey, size: 18),
            title: Text(getName(item), style: TextStyle(
              fontSize: 13, color: isActive(item) ? context.colors.textPrimary : context.colors.textSecondary,
              decoration: isActive(item) ? null : TextDecoration.lineThrough,
            )),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit, size: 16), color: AppColors.primary,
                onPressed: () => _showEditDialog(context, item)),
              IconButton(
                icon: Icon(isActive(item) ? Icons.visibility_off : Icons.visibility, size: 16),
                color: isActive(item) ? Colors.grey : AppColors.incomeGreen,
                onPressed: () => onToggle(item),
              ),
            ]),
          )),
        ]),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('إضافة $title'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'الاسم'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () { if (ctrl.text.isNotEmpty) { onAdd(ctrl.text); Navigator.pop(context); } },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, T item) {
    final ctrl = TextEditingController(text: getName(item));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('تعديل $title'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'الاسم'), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () { if (ctrl.text.isNotEmpty) { onEdit(item, ctrl.text); Navigator.pop(context); } },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

class _CurrencySection extends StatelessWidget {
  final LookupsLoaded state;
  const _CurrencySection({required this.state});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('العملات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
            IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.primary),
              onPressed: () => _showAddDialog(context),
            ),
          ]),
          const Divider(),
          ...state.currencies.map((c) => ListTile(
            dense: true,
            leading: Icon(c.isActive ? Icons.check_circle : Icons.cancel,
              color: c.isActive ? AppColors.incomeGreen : Colors.grey, size: 18),
            title: Text('${c.name} (${c.symbol})', style: TextStyle(
              fontSize: 13, color: c.isActive ? context.colors.textPrimary : context.colors.textSecondary,
              decoration: c.isActive ? null : TextDecoration.lineThrough,
            )),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit, size: 16), color: AppColors.primary,
                onPressed: () => _showEditDialog(context, c)),
              IconButton(
                icon: Icon(c.isActive ? Icons.visibility_off : Icons.visibility, size: 16),
                color: c.isActive ? Colors.grey : AppColors.incomeGreen,
                onPressed: () => context.read<LookupsCubit>().updateCurrencyItem(c.copyWith(isActive: !c.isActive)),
              ),
            ]),
          )),
        ]),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final symCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('إضافة عملة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 8),
          TextField(controller: symCtrl, decoration: const InputDecoration(labelText: 'الرمز')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && symCtrl.text.isNotEmpty) {
                context.read<LookupsCubit>().addCurrencyItem(nameCtrl.text, symCtrl.text);
                Navigator.pop(context);
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, Currency c) {
    final nameCtrl = TextEditingController(text: c.name);
    final symCtrl = TextEditingController(text: c.symbol);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تعديل عملة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 8),
          TextField(controller: symCtrl, decoration: const InputDecoration(labelText: 'الرمز')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              context.read<LookupsCubit>().updateCurrencyItem(c.copyWith(name: nameCtrl.text, symbol: symCtrl.text));
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

// ─── Import Tab ───────────────────────────────────────────────────────────────

class _ImportTab extends StatefulWidget {
  @override
  State<_ImportTab> createState() => _ImportTabState();
}

class _ImportTabState extends State<_ImportTab> {
  bool _loading = false;
  String? _resultMessage;
  bool _success = false;

  ExcelDataSeeder get _seeder => sl<ExcelDataSeeder>();

  Future<void> _runImport({bool force = false}) async {
    if (!force && _seeder.isImportDone()) {
      setState(() {
        _resultMessage = 'تم الاستيراد مسبقاً. استخدم "إعادة الاستيراد" لاستبدال البيانات.';
        _success = false;
      });
      return;
    }
    setState(() { _loading = true; _resultMessage = null; });
    try {
      if (force) await _seeder.resetImportFlag();
      final count = await _seeder.importAll();
      setState(() {
        _resultMessage = 'تم استيراد $count سجلاً بنجاح من ملف Excel.';
        _success = true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _resultMessage = 'حدث خطأ أثناء الاستيراد: $e';
        _success = false;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final alreadyDone = _seeder.isImportDone();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.upload_file, size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              const Text('استيراد بيانات Excel',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                'يستورد هذا الأمر جميع البيانات المستخرجة من ملف الإدارة المالية_شبكة_سوفت_v2.xlsx:\n'
                '• 51 معاملة (دخل/مصروف)\n'
                '• 23 بطاقة زياد مرتجى\n'
                '• 22 تحويل',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.colors.textSecondary, height: 1.6),
              ),
              const SizedBox(height: 8),
              if (alreadyDone && _resultMessage == null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.incomeGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.incomeGreen.withValues(alpha: 0.4)),
                  ),
                  child: const Text('✓ تم استيراد البيانات مسبقاً',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.incomeGreen, fontWeight: FontWeight.bold)),
                ),
              if (_resultMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (_success ? AppColors.incomeGreen : AppColors.error).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: (_success ? AppColors.incomeGreen : AppColors.error).withValues(alpha: 0.4)),
                  ),
                  child: Text(_resultMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _success ? AppColors.incomeGreen : AppColors.error, fontWeight: FontWeight.bold)),
                ),
              ],
              const SizedBox(height: 24),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else ...[
                ElevatedButton.icon(
                  onPressed: () => _runImport(force: false),
                  icon: const Icon(Icons.download_done),
                  label: const Text('استيراد البيانات'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('تأكيد إعادة الاستيراد'),
                        content: const Text('سيتم إضافة البيانات مجدداً. إذا كانت موجودة ستتضاعف. هل تريد المتابعة؟'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('متابعة')),
                        ],
                      ),
                    );
                    if (confirm == true && mounted) _runImport(force: true);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة الاستيراد'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

// ─── Backup Tab ───────────────────────────────────────────────────────────────

class _BackupTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BackupCubit, BackupState>(
      listener: (ctx, state) {
        if (state is BackupSuccess) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text('تم الحفظ: ${state.path}'), backgroundColor: AppColors.incomeGreen));
        } else if (state is RestoreSuccess) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(content: Text('تمت الاستعادة بنجاح. أعد تشغيل التطبيق.'), backgroundColor: AppColors.incomeGreen));
        } else if (state is BackupFailureState) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text('خطأ: ${state.message}'), backgroundColor: AppColors.error));
        }
      },
      builder: (ctx, state) {
        final isLoading = state is BackupInProgress;
        final lastDate = state is BackupIdle ? state.lastBackupDate
            : state is BackupSuccess ? state.lastBackupDate : null;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.backup, size: 64, color: AppColors.primary),
                  const SizedBox(height: 16),
                  const Text('النسخ الاحتياطي والاستعادة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (lastDate != null)
                    Text('آخر نسخة احتياطية: ${lastDate.substring(0, 10)}',
                      style: TextStyle(color: context.colors.textSecondary)),
                  const SizedBox(height: 32),
                  if (isLoading) const CircularProgressIndicator()
                  else ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => ctx.read<BackupCubit>().backup(),
                        icon: const Icon(Icons.save),
                        label: const Text('إنشاء نسخة احتياطية'),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.custom, allowedExtensions: ['zip']);
                          if (result != null && result.files.single.path != null) {
                            if (ctx.mounted) ctx.read<BackupCubit>().restore(result.files.single.path!);
                          }
                        },
                        icon: const Icon(Icons.restore),
                        label: const Text('استعادة من نسخة احتياطية'),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
