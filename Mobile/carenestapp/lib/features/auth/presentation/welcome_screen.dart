import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_brand.dart';
import '../../profile/presentation/profile_completeness_screen.dart';
import '../../../core/network/api_client.dart';
import 'login_screen.dart';
import '../../subscription/presentation/subscription_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.fullName});

  final String fullName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CareNestColors.mist,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CareNestBrand(),
                  const SizedBox(height: 42),
                  const Icon(
                    Icons.favorite_rounded,
                    size: 58,
                    color: CareNestColors.peach,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Xin chào, $fullName',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () async {
                      try {
                        await ApiClient.shared.logout();
                      } catch (_) {
                        /* Local credentials are cleared even when offline. */
                      }
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (_) => false,
                        );
                      }
                    },
                    child: const Text('Đăng xuất'),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.workspace_premium_outlined),
                    label: const Text('Gói dịch vụ và thanh toán'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ProfileCompletenessScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.account_circle_outlined),
                    label: const Text('Độ hoàn thiện hồ sơ'),
                  ),
                  Text(
                    'Bạn đã đăng nhập thành công. Màn hình này là điểm nối tạm thời trước khi tích hợp trang chủ và luồng onboarding của CareNest.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: CareNestColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
