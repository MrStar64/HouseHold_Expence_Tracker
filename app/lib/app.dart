import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'providers/settings_provider.dart';
import 'ui/shell/pin_lock_screen.dart';
import 'ui/shell/responsive_shell.dart';

class HouseholdExpenseApp extends ConsumerStatefulWidget {
  const HouseholdExpenseApp({super.key});

  @override
  ConsumerState<HouseholdExpenseApp> createState() =>
      _HouseholdExpenseAppState();
}

class _HouseholdExpenseAppState extends ConsumerState<HouseholdExpenseApp> {
  bool _unlocked = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final needsPin = settings.hasPin && !_unlocked;

    return MaterialApp(
      title: 'Household Expense Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      home: needsPin
          ? PinLockScreen(
              title: 'Enter PIN',
              subtitle: 'Unlock Household Expense Tracker',
              onCompleted: (pin) async {
                if (ref.read(settingsProvider.notifier).verifyPin(pin)) {
                  setState(() => _unlocked = true);
                  return null;
                }
                return 'Incorrect PIN';
              },
            )
          : const ResponsiveShell(),
    );
  }
}
