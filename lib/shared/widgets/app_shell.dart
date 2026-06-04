import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/di/injection_container.dart';
import '../../core/state/data_changed_notifier.dart';
import '../../core/state/date_range_cubit.dart';
import '../../objectbox/objectbox_store.dart';
import '../../core/theme/app_colors.dart';
import '../../features/backup/presentation/cubit/backup_cubit.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/linked_outflows/presentation/cubit/linked_outflows_cubit.dart';
import '../../features/linked_outflows/presentation/pages/linked_outflows_page.dart';
import '../../features/lookups/presentation/cubit/lookups_cubit.dart';
import '../../features/lookups/presentation/pages/settings_page.dart';
import '../../features/reports/presentation/cubit/reports_cubit.dart';
import '../../features/reports/presentation/pages/reports_page.dart';
import '../../features/transactions/presentation/cubit/transactions_cubit.dart';
import '../../features/transactions/presentation/pages/transactions_page.dart';
import '../../features/transfers/presentation/cubit/transfers_cubit.dart';
import '../../features/transfers/presentation/pages/transfers_page.dart';
import '../../features/ziad_cards/presentation/cubit/ziad_cards_cubit.dart';
import '../../features/ziad_cards/presentation/pages/ziad_cards_page.dart';
import '../../features/loans/presentation/cubit/loans_cubit.dart';
import '../../features/loans/presentation/pages/loans_page.dart';
import '../../features/profit_distribution/presentation/cubit/distribution_cubit.dart';
import '../../features/profit_distribution/presentation/pages/distribution_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WindowListener {
  int _selectedIndex = 0;

  // Aggregate-view cubits — held here so we can reload them on data change
  late final DashboardCubit _dashboardCubit;
  late final ReportsCubit _reportsCubit;
  late final LinkedOutflowsCubit _linkedCubit;

  StreamSubscription<void>? _dataSub;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.setPreventClose(true);

    _dashboardCubit = sl<DashboardCubit>();
    _reportsCubit   = sl<ReportsCubit>();
    _linkedCubit    = sl<LinkedOutflowsCubit>();

    // Subscribe once — reload aggregate views whenever any write cubit mutates data
    _dataSub = sl<DataChangedNotifier>().stream.listen((_) => _refreshAggregates());
  }

  @override
  void dispose() {
    _dataSub?.cancel();
    _dashboardCubit.close();
    _reportsCubit.close();
    _linkedCubit.close();
    windowManager.removeListener(this);
    super.dispose();
  }

  /// Reload all aggregate-view cubits using the currently selected date range.
  void _refreshAggregates() {
    final range = sl<DateRangeCubit>().state;
    _dashboardCubit.load(from: range.from, to: range.to);
    _reportsCubit.load(from: range.from, to: range.to);
    _linkedCubit.load(from: range.from, to: range.to);
  }

  @override
  Future<void> onWindowClose() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.exit_to_app, color: Color(0xFFE53935)),
          SizedBox(width: 10),
          Text('إغلاق التطبيق'),
        ]),
        content: const Text(
          'هل أنت متأكد أنك تريد إغلاق التطبيق؟',
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.exit_to_app, size: 18),
            label: const Text('تأكيد الإغلاق'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      sl<ObjectBoxStore>().close();
      await windowManager.setPreventClose(false);
      await windowManager.close();
    }
  }

  static const _navWidth = 90.0;

  static const _navItems = [
    (icon: Icons.dashboard,   label: 'لوحة التحكم'),
    (icon: Icons.receipt_long, label: 'المعاملات'),
    (icon: Icons.swap_horiz,  label: 'التحويلات'),
    (icon: Icons.credit_card, label: 'فواتير البطاقات'),
    (icon: Icons.output,      label: 'الصادرات'),
    (icon: Icons.handshake,   label: 'السلف والديون'),
    (icon: Icons.pie_chart,   label: 'توزيع الأرباح'),
    (icon: Icons.bar_chart,   label: 'التقارير'),
    (icon: Icons.settings,    label: 'الإعدادات'),
  ];

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        // Use existing cubit instance (held in state)
        return BlocProvider.value(
          value: _dashboardCubit,
          child: const DashboardPage(),
        );
      case 1:
        return BlocProvider(
          create: (_) => sl<TransactionsCubit>(),
          child: const TransactionsPage(),
        );
      case 2:
        return BlocProvider(
          create: (_) => sl<TransfersCubit>(),
          child: const TransfersPage(),
        );
      case 3:
        return BlocProvider(
          create: (_) => sl<ZiadCardsCubit>(),
          child: const ZiadCardsPage(),
        );
      case 4:
        // Use existing cubit instance (held in state)
        return BlocProvider.value(
          value: _linkedCubit,
          child: const LinkedOutflowsPage(),
        );
      case 5:
        return BlocProvider(
          create: (_) => sl<LoansCubit>(),
          child: const LoansPage(),
        );
      case 6:
        return BlocProvider(
          create: (_) => sl<DistributionCubit>(),
          child: const DistributionPage(),
        );
      case 7:
        // Use existing cubit instance (held in state)
        return BlocProvider.value(
          value: _reportsCubit,
          child: const ReportsPage(),
        );
      case 8:
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<LookupsCubit>()),
            BlocProvider(create: (_) => sl<BackupCubit>()),
            BlocProvider(create: (_) => sl<LoansCubit>()),
          ],
          child: const SettingsPage(),
        );
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _buildNavRail(context),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: List.generate(_navItems.length, _buildPage),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavRail(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Container(
        width: _navWidth,
        decoration: const BoxDecoration(
          color: AppColors.navRailBg,
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/app_icon.svg',
                      width: 56,
                      height: 56,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(color: Colors.white24, height: 1, thickness: 1),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: _navItems.asMap().entries.map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    final selected = _selectedIndex == i;
                    return Tooltip(
                      message: item.label,
                      preferBelow: false,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: InkWell(
                          onTap: () => setState(() => _selectedIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: 4),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.navRailSelected.withValues(alpha: 0.25)
                                  : Colors.transparent,
                              border: selected
                                  ? const Border(
                                      left: BorderSide(
                                          color: Colors.white, width: 3))
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  item.icon,
                                  color: selected ? Colors.white : Colors.white60,
                                  size: 20,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white60,
                                    fontSize: 8.5,
                                    fontWeight: selected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
