import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/water_provider.dart';
import '../services/notification_service.dart';
import 'analytics_history_screen.dart';
import 'home_screen.dart';
import 'medicine_screen.dart';

enum _Tab { home, medicine, analytics }

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  _Tab _tab = _Tab.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final water = context.read<WaterProvider>();
      final medicine = context.read<MedicineProvider>();

      water.refreshDayIfNeeded();
      // Re-register reminders so they follow timezone / daylight-saving changes.
      NotificationService.resyncReminders(water);
      if (water.medicineEnabled) medicine.rescheduleAll();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The app may stay alive past midnight; start the new day when it returns.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<WaterProvider>().refreshDayIfNeeded();
    }
  }

  Widget _page(_Tab tab) {
    switch (tab) {
      case _Tab.home:
        return const HomeScreen();
      case _Tab.medicine:
        return const MedicineScreen();
      case _Tab.analytics:
        return const AnalyticsHistoryScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicineOn =
        context.select<WaterProvider, bool>((w) => w.medicineEnabled);

    final tabs = [
      _Tab.home,
      if (medicineOn) _Tab.medicine,
      _Tab.analytics,
    ];
    final current = tabs.contains(_tab) ? _tab : _Tab.home;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.02),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey(current), child: _page(current)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.indexOf(current),
        onDestinationSelected: (index) {
          HapticFeedback.selectionClick();
          setState(() => _tab = tabs[index]);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop_rounded),
            label: 'Home',
          ),
          if (medicineOn)
            const NavigationDestination(
              icon: Icon(Icons.medication_outlined),
              selectedIcon: Icon(Icons.medication_rounded),
              label: 'Medicine',
            ),
          const NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }
}
