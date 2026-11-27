import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await ref.read(contentProvider.future);
    // Load store offerings so the first paywall can show real prices; never block for long.
    await ref.read(proProvider.notifier).start().timeout(const Duration(seconds: 3), onTimeout: () {});
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    context.go(ref.read(appProvider).onboarded ? '/home' : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Scaffold(
      backgroundColor: AppColors.teal,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.verified, size: 56, color: AppColors.tealDeep),
            ),
            const SizedBox(height: 20),
            Text(
              l('app_name'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
