import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/faq/presentation/faq_page.dart';
import 'features/home/presentation/home_page.dart';
import 'features/moderator/presentation/moderator_shell.dart';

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
      home: const HomePage(),
      routes: {
        '/faq': (_) => const FaqPage(),
        '/moderator': (_) => const ModeratorShell(),
      },
    );
  }
}

// Kept as an alias so existing integrations that import MyApp do not break.
class MyApp extends CareNestApp {
  const MyApp({super.key});
}
