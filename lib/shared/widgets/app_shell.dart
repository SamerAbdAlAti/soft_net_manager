import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection_container.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_cubit.dart';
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

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _navItems = [
    (icon: Icons.dashboard, label: 'لوحة التحكم'),
    (icon: Icons.receipt_long, label: 'المعاملات'),
    (icon: Icons.swap_horiz, label: 'التحويلات'),
    (icon: Icons.credit_card, label: 'بطاقات زياد'),
    (icon: Icons.output, label: 'الصادرات'),
    (icon: Icons.bar_chart, label: 'التقارير'),
    (icon: Icons.settings, label: 'الإعدادات'),
  ];

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return BlocProvider(
          create: (_) => sl<DashboardCubit>(),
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
        return BlocProvider(
          create: (_) => sl<LinkedOutflowsCubit>(),
          child: const LinkedOutflowsPage(),
        );
      case 5:
        return BlocProvider(
          create: (_) => sl<ReportsCubit>(),
          child: const ReportsPage(),
        );
      case 6:
        return MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<LookupsCubit>()),
            BlocProvider(create: (_) => sl<BackupCubit>()),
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
          // Navigation Rail
          Container(
            decoration: const BoxDecoration(
              color: AppColors.navRailBg,
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
            ),
            child: NavigationRail(
              backgroundColor: AppColors.navRailBg,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.navRailSelected.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.account_balance,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(height: 4),
                    const Text('شبكة سوفت',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    // Theme toggle
                    BlocBuilder<ThemeCubit, ThemeMode>(
                      builder: (ctx, mode) {
                        final dark = mode == ThemeMode.dark;
                        return Tooltip(
                          message: dark ? 'الوضع الفاتح' : 'الوضع الداكن',
                          child: IconButton(
                            icon: Icon(
                              dark ? Icons.light_mode : Icons.dark_mode,
                              color: Colors.white70,
                              size: 20,
                            ),
                            onPressed: () => ctx.read<ThemeCubit>().toggle(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              destinations: _navItems
                  .map((item) => NavigationRailDestination(
                        icon: Icon(item.icon),
                        label: Text(item.label),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                      ))
                  .toList(),
            ),
          ),
          // Page content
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
}
