import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'providers/medicine_provider.dart';
import 'providers/water_provider.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('waterBox');
  await Hive.openBox('medicineBox');

  await NotificationService.init();

  runApp(const HydroFlowApp());
}

class HydroFlowApp extends StatelessWidget {
  const HydroFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WaterProvider()),
        ChangeNotifierProvider(
          create: (_) => MedicineProvider(
            scheduler: NotificationService.scheduleMedicine,
            canceller: NotificationService.cancelMedicine,
          ),
        ),
      ],
      child: Consumer<WaterProvider>(
        builder: (context, water, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'HydroFlow',
            themeMode: water.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: _lightTheme(),
            darkTheme: _darkTheme(),
            // Route to onboarding on first launch, main app otherwise
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: water.hasCompletedOnboarding
                  ? const MainNavigationScreen(key: ValueKey('app'))
                  : const OnboardingFlow(key: ValueKey('onboarding')),
            ),
          );
        },
      ),
    );
  }

  ThemeData _lightTheme() => ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2F80ED),
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: const Color(0xFFF4F7FF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F7FF),
          elevation: 0,
          foregroundColor: Colors.black87,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFEAF4FF),
          elevation: 0,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => TextStyle(
              fontSize: 12,
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: s.contains(WidgetState.selected)
                  ? const Color(0xFF1C69CC)
                  : const Color(0xFF5B6B7B),
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? const Color(0xFF1C69CC)
                  : const Color(0xFF5B6B7B),
            ),
          ),
        ),
        cardColor: Colors.white,
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? const Color(0xFF2F80ED)
                : Colors.white,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? const Color(0xFFBDD9FD)
                : Colors.grey.shade300,
          ),
        ),
      );

  ThemeData _darkTheme() => ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2F80ED),
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: const Color(0xFF0F1720),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1720),
          elevation: 0,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF18222D),
          indicatorColor: const Color(0xFF223040),
          elevation: 0,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => TextStyle(
              fontSize: 12,
              fontWeight: s.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: s.contains(WidgetState.selected)
                  ? const Color(0xFF5DA9FF)
                  : const Color(0xFF94A3B8),
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? const Color(0xFF5DA9FF)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ),
        cardColor: const Color(0xFF18222D),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? const Color(0xFF5DA9FF)
                : Colors.white,
          ),
          trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? const Color(0xFF2A4A6E)
                : const Color(0xFF314255),
          ),
        ),
      );
}
