import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/models/authenticated_user.dart';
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
      home: const _SessionEntry(),
      routes: {
        '/faq': (_) => const FaqPage(),
        '/moderator': (_) => const ModeratorShell(),
      },
    );
  }
}

class _SessionEntry extends StatefulWidget {
  const _SessionEntry();

  @override
  State<_SessionEntry> createState() => _SessionEntryState();
}

class _SessionEntryState extends State<_SessionEntry> {
  late final Future<AuthenticatedUser?> _user = AuthService().restoreUser();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthenticatedUser?>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user?.hasRole('moderator') == true) {
          return ModeratorShell(moderatorName: user!.displayName);
        }
        return HomePage(user: user);
      },
    );
  }
}

// Kept as an alias so existing integrations that import MyApp do not break.
class MyApp extends CareNestApp {
  const MyApp({super.key});
}
