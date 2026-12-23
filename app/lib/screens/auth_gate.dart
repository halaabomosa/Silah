import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets.dart';
import '../data/providers.dart';
import 'home_shell.dart';
import 'splash_screen.dart';
import 'welcome.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(authStateProvider);
    return a.when(
      data: (u) => u == null ? const WelcomeScreen() : const HomeShell(),
      loading: () => const SplashScreen(),
      error: (e, _) => Scaffold(
        body: IslamicBackdrop(
          child: ErrorBox(
            message: e.toString(),
            onRetry: () => ref.invalidate(authStateProvider),
          ),
        ),
      ),
    );
  }
}
