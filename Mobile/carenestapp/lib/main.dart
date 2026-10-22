import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/session_gate.dart';
import 'features/subscription/presentation/subscription_screen.dart';
import 'features/subscription/presentation/payment_result_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CareNestApp());
}

class CareNestApp extends StatelessWidget {
  const CareNestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareNest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SessionGate(),
      onGenerateRoute: (settings) {
        final uri = Uri.tryParse(settings.name ?? '/');
        if (uri?.path == '/subscriptions') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const SessionGate(
              authenticatedDestination: SubscriptionScreen(),
            ),
          );
        }
        if (uri?.path == '/payment-result') {
          final id =
              uri?.queryParameters['transactionId'] ??
              Uri.base.queryParameters['transactionId'];
          if (id != null &&
              RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')
                  .hasMatch(id)) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => SessionGate(
                authenticatedDestination: PaymentResultScreen(
                  transactionId: id,
                ),
              ),
            );
          }
        }
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const SessionGate(),
        );
      },
    );
  }
}

// Kept as an alias so existing integrations that import MyApp do not break.
class MyApp extends CareNestApp {
  const MyApp({super.key});
}
