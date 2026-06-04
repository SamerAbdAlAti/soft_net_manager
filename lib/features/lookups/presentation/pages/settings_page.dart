import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/state/data_changed_notifier.dart';
import '../../../../core/state/date_range_cubit.dart';
import '../../../../core/state/font_scale_cubit.dart';
import '../../../../core/utils/date_format_utils.dart';
import '../../../../core/seeding/excel_data_seeder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../features/backup/presentation/cubit/backup_cubit.dart';
import '../../../../features/loans/domain/entities/partner_entity.dart';
import '../../../../features/loans/presentation/cubit/loans_cubit.dart';
import '../../../../objectbox/objectbox_store.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../data/datasources/lookups_local_datasource.dart';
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
    _tabCtrl = TabController(length: 4, vsync: this);
    context.read<LookupsCubit>().loadAll();
    context.read<BackupCubit>().loadLastBackup();
    context.read<LoansCubit>().load();
  }

  @override
  void didUpdateWidget(SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_tabCtrl.length != 4) {
      _tabCtrl.dispose();
      _tabCtrl = TabController(length: 4, vsync: this);
    }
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
            Tab(icon: Icon(Icons.list),       text: 'القوائم المرجعية'),
            Tab(icon: Icon(Icons.people),     text: 'الشركاء'),
            Tab(icon: Icon(Icons.calculate),  text: 'خيارات الحساب'),
            Tab(icon: Icon(Icons.backup),     text: 'النسخ الاحتياطي'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _LookupsTab(),
          const _PartnersTab(),
          const _CalcOptionsTab(),
          _BackupTab(),
        ],
      ),
    );
  }
}

// ─── Date Preset Section ──────────────────────────────────────────────────────

class _DatePresetSection extends StatefulWidget {
  const _DatePresetSection();
  @override
  State<_DatePresetSection> createState() => _DatePresetSectionState();
}

class _DatePresetSectionState extends State<_DatePresetSection> {
  Future<void> _pickDate(DateTime current, bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('ar'),
    );
    if (!mounted || picked == null) return;
    final s = context.read<DateRangeCubit>().state;
    context.read<DateRangeCubit>().setRange(
      isFrom ? picked : s.from,
      isFrom ? s.to : picked,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return BlocBuilder<DateRangeCubit, DateRangeState>(
      builder: (ctx, state) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.date_range, color: AppColors.primary, size: 18),
                SizedBox(width: 8),
                Text('الفترة الزمنية',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
              ]),
              const SizedBox(height: 14),
              // From / To date pickers
              Row(children: [
                const Text('من:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 10),
                _DatePickerButton(
                  label: DateFormatUtils.formatDate(state.from),
                  onTap: () => _pickDate(state.from, true),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('—', style: TextStyle(color: ctx.colors.textSecondary, fontSize: 16)),
                ),
                const Text('إلى:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 10),
                _DatePickerButton(
                  label: DateFormatUtils.formatDate(state.to),
                  onTap: () => _pickDate(state.to, false),
                ),
              ]),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              // Preset buttons
              const Text('اختيار سريع:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _PresetChip(
                  label: 'هذا الشهر',
                  onTap: () => ctx.read<DateRangeCubit>().setRange(
                    DateTime(now.year, now.month, 1),
                    DateFormatUtils.today,
                  ),
                ),
                _PresetChip(
                  label: 'آخر 3 شهور',
                  onTap: () => ctx.read<DateRangeCubit>().setRange(
                    DateTime(now.year, now.month - 2, 1),
                    DateFormatUtils.today,
                  ),
                ),
                _PresetChip(
                  label: 'هذا العام',
                  onTap: () => ctx.read<DateRangeCubit>().setRange(
                    DateTime(now.year, 1, 1),
                    DateFormatUtils.today,
                  ),
                ),
              ]),
            ]),
          ),
        );
      },
    );
  }
}

class _DatePickerButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DatePickerButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(6),
            color: AppColors.primary.withValues(alpha: 0.05),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: AppColors.primary.withValues(alpha: 0.12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Text(label,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

// ─── Font Size Section ────────────────────────────────────────────────────────

class _FontSizeSection extends StatelessWidget {
  const _FontSizeSection();

  static const _presets = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0];

  String _pct(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FontScaleCubit, double>(
      builder: (ctx, scale) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.text_fields, color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                const Text('حجم الخط',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_pct(scale),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
              ]),
              const SizedBox(height: 12),
              // Slider
              SliderTheme(
                data: SliderTheme.of(ctx).copyWith(
                  activeTrackColor: AppColors.primary,
                  thumbColor: AppColors.primary,
                  inactiveTrackColor: AppColors.primary.withValues(alpha: 0.2),
                  overlayColor: AppColors.primary.withValues(alpha: 0.1),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: scale,
                  min: 1.0,
                  max: 3.0,
                  divisions: 20,
                  onChanged: (v) => ctx.read<FontScaleCubit>().setScale(v),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('100%', style: TextStyle(fontSize: 11, color: ctx.colors.textSecondary)),
                  Text('200%', style: TextStyle(fontSize: 11, color: ctx.colors.textSecondary)),
                  Text('300%', style: TextStyle(fontSize: 11, color: ctx.colors.textSecondary)),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              // Preset chips
              const Text('اختيار سريع:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((p) {
                  final active = (scale - p).abs() < 0.01;
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => ctx.read<FontScaleCubit>().setScale(p),
                      borderRadius: BorderRadius.circular(20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: active
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.1),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: active ? 1 : 0.3),
                          ),
                        ),
                        child: Text(
                          _pct(p),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              // Live preview
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  color: AppColors.primary.withValues(alpha: 0.04),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('معاينة النص',
                      style: TextStyle(
                          fontSize: 11, color: ctx.colors.textSecondary)),
                  const SizedBox(height: 4),
                  const Text('شبكة سوفت - إدارة مالية',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const Text('المعاملات والتحويلات المالية', style: TextStyle(fontSize: 13)),
                  Text('123,456.78 ₪', style: TextStyle(fontSize: 13, color: ctx.colors.textSecondary)),
                ]),
              ),
            ]),
          ),
        );
      },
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Date range presets
            const _DatePresetSection(),
            const SizedBox(height: 16),
            // Font size
            const _FontSizeSection(),
            const SizedBox(height: 16),
            // Theme toggle
            BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (ctx2, mode) {
                final dark = mode == ThemeMode.dark;
                return Card(
                  child: ListTile(
                    leading: Icon(dark ? Icons.dark_mode : Icons.light_mode,
                        color: AppColors.primary),
                    title: const Text('مظهر التطبيق'),
                    subtitle: Text(dark ? 'الوضع الداكن' : 'الوضع الفاتح'),
                    trailing: Switch(
                      value: dark,
                      activeThumbColor: AppColors.primary,
                      onChanged: (_) => ctx2.read<ThemeCubit>().toggle(),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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

// ─── Partners Tab ─────────────────────────────────────────────────────────────

class _PartnersTab extends StatefulWidget {
  const _PartnersTab();
  @override
  State<_PartnersTab> createState() => _PartnersTabState();
}

class _PartnersTabState extends State<_PartnersTab> {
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

  void _save(BuildContext ctx) {
    if (!_formKey.currentState!.validate()) return;
    ctx.read<LoansCubit>().savePartner(PartnerEntity(
      id: _editing?.id ?? 0,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      sharePercentage: double.tryParse(_percentCtrl.text) ?? 0,
    ));
    _clearEdit();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoansCubit, LoansState>(
      builder: (ctx, state) {
        final partners = state is LoansLoaded ? state.partners : <PartnerEntity>[];
        final totalPercent = partners.fold(0.0, (s, p) => s + p.sharePercentage);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Percentage summary
            if (partners.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: totalPercent == 100
                      ? AppColors.incomeGreen.withValues(alpha: 0.1)
                      : AppColors.pendingOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: totalPercent == 100 ? AppColors.incomeGreen : AppColors.pendingOrange,
                  ),
                ),
                child: Row(children: [
                  Icon(
                    totalPercent == 100 ? Icons.check_circle : Icons.warning_amber,
                    color: totalPercent == 100 ? AppColors.incomeGreen : AppColors.pendingOrange,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'مجموع النسب: ${totalPercent.toStringAsFixed(1)}%'
                    '${totalPercent == 100 ? '  ✓' : '  (يجب أن يكون 100%)'}',
                    style: TextStyle(
                      color: totalPercent == 100 ? AppColors.incomeGreen : AppColors.pendingOrange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ]),
              ),

            // Add/edit form
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      _editing == null ? 'إضافة شريك جديد' : 'تعديل: ${_editing!.name}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold,
                          color: AppColors.primary),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'اسم الشريك', isDense: true),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: TextFormField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(labelText: 'الهاتف', isDense: true),
                      )),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 110,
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
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () => _save(ctx),
                        child: Text(_editing == null ? 'إضافة' : 'تحديث'),
                      ),
                      if (_editing != null) ...[
                        const SizedBox(width: 8),
                        TextButton(onPressed: _clearEdit, child: const Text('إلغاء')),
                      ],
                    ]),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Partners list
            if (partners.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('لا يوجد شركاء مسجلون', style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              Card(
                child: Column(children: [
                  ...partners.map((p) => ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                      child: Text(p.name.isNotEmpty ? p.name[0] : '?',
                          style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                    ),
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([
                      if (p.phone.isNotEmpty) p.phone,
                      if (p.sharePercentage > 0) '${p.sharePercentage.toStringAsFixed(1)}%',
                    ].join('  •  '),
                        style: TextStyle(color: context.colors.textSecondary, fontSize: 12)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18),
                        color: AppColors.primary,
                        tooltip: 'تعديل',
                        onPressed: () => _startEdit(p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 18),
                        color: AppColors.expenseRed,
                        tooltip: 'حذف',
                        onPressed: () async {
                          if (await showConfirmDialog(context)) {
                            if (ctx.mounted) ctx.read<LoansCubit>().removePartner(p.id);
                          }
                        },
                      ),
                    ]),
                  )),
                ]),
              ),
          ]),
        );
      },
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

// ─── Reset Tab ────────────────────────────────────────────────────────────────

const _kResetPassword = 'Asmer123@@';

class _ResetTab extends StatefulWidget {
  const _ResetTab();
  @override
  State<_ResetTab> createState() => _ResetTabState();
}

class _ResetTabState extends State<_ResetTab> {
  bool _loading = false;
  String? _message;
  bool _success = false;

  Future<void> _promptAndReset() async {
    final passCtrl = TextEditingController();
    bool obscure = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('تصفير البيانات', style: TextStyle(color: Colors.red)),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'سيتم حذف جميع البيانات بشكل نهائي.\nأدخل كلمة السر للمتابعة:',
              style: TextStyle(height: 1.6),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passCtrl,
              obscureText: obscure,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'كلمة السر',
                suffixIcon: IconButton(
                  icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setS(() => obscure = !obscure),
                ),
              ),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تصفير'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    if (passCtrl.text != _kResetPassword) {
      setState(() { _message = 'كلمة السر غير صحيحة.'; _success = false; });
      return;
    }

    setState(() { _loading = true; _message = null; });
    try {
      sl<ObjectBoxStore>().clearAllData();
      final prefs = sl<SharedPreferences>();
      await prefs.remove(AppConstants.seedingDoneKey);
      await prefs.remove('excel_import_done_v1');
      await prefs.remove(AppConstants.lastBackupKey);
      final lookupsDs = sl<LookupsLocalDatasource>();
      await lookupsDs.seedInitialData();
      lookupsDs.cleanupDuplicates();
      setState(() { _success = true; _message = 'تم تصفير البيانات بنجاح. يُنصح بإعادة تشغيل التطبيق.'; });
    } catch (e) {
      setState(() { _success = false; _message = 'حدث خطأ: $e'; });
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.delete_forever, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text('تصفير البيانات',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  '⚠️  تحذير: سيؤدي هذا الإجراء إلى حذف جميع المعاملات والتحويلات والبطاقات والسلف وبيانات توزيع الأرباح بشكل نهائي لا يمكن التراجع عنه.',
                  style: TextStyle(color: Colors.red, height: 1.6),
                  textAlign: TextAlign.center,
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (_success ? AppColors.incomeGreen : AppColors.error).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: (_success ? AppColors.incomeGreen : AppColors.error).withValues(alpha: 0.4)),
                  ),
                  child: Text(_message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _success ? AppColors.incomeGreen : AppColors.error,
                      fontWeight: FontWeight.bold,
                    )),
                ),
              ],
              const SizedBox(height: 24),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else
                ElevatedButton.icon(
                  onPressed: _promptAndReset,
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('تصفير جميع البيانات'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─── Calc Options Tab ─────────────────────────────────────────────────────────

class _CalcOptionsTab extends StatefulWidget {
  const _CalcOptionsTab();
  @override
  State<_CalcOptionsTab> createState() => _CalcOptionsTabState();
}

class _CalcOptionsTabState extends State<_CalcOptionsTab> {
  late bool _loansAsIncome;
  late bool _allTransfersIncome;
  late bool _excludeZiad;

  @override
  void initState() {
    super.initState();
    final prefs = sl<SharedPreferences>();
    _loansAsIncome      = prefs.getBool(AppConstants.loansAsIncomeKey)      ?? false;
    _allTransfersIncome = prefs.getBool(AppConstants.allTransfersIncomeKey) ?? false;
    _excludeZiad        = prefs.getBool(AppConstants.excludeZiadKey)        ?? false;
  }

  Future<void> _save() async {
    final prefs = sl<SharedPreferences>();
    await prefs.setBool(AppConstants.loansAsIncomeKey,      _loansAsIncome);
    await prefs.setBool(AppConstants.allTransfersIncomeKey, _allTransfersIncome);
    await prefs.setBool(AppConstants.excludeZiadKey,        _excludeZiad);
    // Trigger Dashboard + Reports to reload with the new settings
    sl<DataChangedNotifier>().notify();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Header ────────────────────────────────────────────────────
            Row(children: [
              const Icon(Icons.calculate, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              const Text('خيارات حساب توزيع الأرباح',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
            ]),
            const SizedBox(height: 6),
            Text(
              'تُطبَّق هذه الخيارات تلقائياً عند فتح صفحة توزيع الأرباح.',
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
            ),
            const SizedBox(height: 20),

            // ── Options card ──────────────────────────────────────────────
            Card(
              child: Column(children: [

                // Option 1 — loans as income
                _OptionTile(
                  icon: Icons.person_add_alt,
                  iconColor: AppColors.incomeGreen,
                  title: 'احتساب رصيد سلف الشركاء كدخل',
                  subtitle: 'يُضاف إجمالي رصيد الديون المستحقة على الشركاء إلى الدخل '
                      'عند حساب الأرباح القابلة للتوزيع.',
                  value: _loansAsIncome,
                  onChanged: (v) { setState(() => _loansAsIncome = v); _save(); },
                ),

                Divider(height: 1, indent: 16, endIndent: 16,
                    color: context.colors.divider),

                // Option 2 — all transfers as income
                _OptionTile(
                  icon: Icons.swap_horiz,
                  iconColor: Colors.teal,
                  title: 'تضمين الحوالات غير المؤكدة كدخل',
                  subtitle: 'إضافة الحوالات في حالة "لم يتم التحويل" إلى الدخل '
                      'إضافةً إلى الحوالات المؤكدة.',
                  value: _allTransfersIncome,
                  onChanged: (v) { setState(() => _allTransfersIncome = v); _save(); },
                ),

                Divider(height: 1, indent: 16, endIndent: 16,
                    color: context.colors.divider),

                // Option 3 — exclude Ziad cards
                _OptionTile(
                  icon: Icons.credit_card_off,
                  iconColor: Colors.orange,
                  title: 'استبعاد فواتير البطاقات من المصروفات',
                  subtitle: 'عدم احتساب مبالغ فواتير البطاقات (زياد) ضمن المصروفات '
                      'عند حساب صافي الأرباح.',
                  value: _excludeZiad,
                  onChanged: (v) { setState(() => _excludeZiad = v); _save(); },
                ),
              ]),
            ),

            const SizedBox(height: 16),

            // ── Info note ─────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'يمكن تعديل هذه الخيارات مؤقتاً من داخل صفحة "توزيع الأرباح" '
                    'لكل عملية حساب على حدة. التغييرات هنا تُحدِّث القيمة الافتراضية.',
                    style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      secondary: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(subtitle,
            style: TextStyle(fontSize: 11, color: context.colors.textSecondary)),
      ),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.primary,
      activeTrackColor: AppColors.primary.withValues(alpha: 0.35),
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
          final fileName = state.path.split(RegExp(r'[/\\]')).last;
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('تم الحفظ: $fileName')),
              ]),
              backgroundColor: AppColors.incomeGreen,
              duration: const Duration(seconds: 4),
            ),
          );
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

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(children: [
                // ── Backup & Restore card ────────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.backup, size: 56, color: AppColors.primary),
                      const SizedBox(height: 12),
                      const Text('النسخ الاحتياطي والاستعادة',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      if (lastDate != null)
                        Text('آخر نسخة احتياطية: ${lastDate.substring(0, 10)}',
                            style: TextStyle(color: context.colors.textSecondary)),
                      const SizedBox(height: 24),
                      if (isLoading)
                        const CircularProgressIndicator()
                      else ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final now = DateTime.now();
                              final defaultName =
                                  'backup_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.zip';
                              final savePath = await FilePicker.platform.saveFile(
                                dialogTitle: 'حفظ النسخة الاحتياطية',
                                fileName: defaultName,
                                type: FileType.custom,
                                allowedExtensions: ['zip'],
                              );
                              if (savePath != null && ctx.mounted) {
                                final path = savePath.endsWith('.zip') ? savePath : '$savePath.zip';
                                ctx.read<BackupCubit>().backup(savePath: path);
                              }
                            },
                            icon: const Icon(Icons.save),
                            label: const Text('إنشاء نسخة احتياطية'),
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          ),
                        ),
                        const SizedBox(height: 12),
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
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
                const SizedBox(height: 20),
                // ── Reset card ───────────────────────────────────────────
                const _ResetTab(),
              ]),
            ),
          ),
        );
      },
    );
  }
}
