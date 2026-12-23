import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/ornaments.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/providers.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;

  Future<void> _guest() async {
    final tr = ref.read(trProvider);
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).guest();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${tr('login_error')} (${e.code})')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final name = tr('app_name');
    final parts = name.split(' - ');
    return Scaffold(
      backgroundColor: AppColors.navy950,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.navy950,
              Color(0xFF0E1D45),
              Color(0xFF1B2F5E),
              Color(0xFF2A3566),
              AppColors.navy950,
            ],
            stops: [0.0, 0.35, 0.58, 0.7, 0.92],
          ),
        ),
        child: Stack(children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                  painter: StarfieldPainter(color: AppColors.cream, density: 1.3)),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final h = box.maxHeight;
              final compact = h < 640;
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: h),
                  child: IntrinsicHeight(
                    child: Column(children: [
                      SizedBox(height: compact ? 16 : h * 0.05),
                      FadeInUp(
                        child: SizedBox(
                          width: compact ? 56 : 72,
                          height: compact ? 56 : 72,
                          child: const CustomPaint(painter: CrescentPainter()),
                        ),
                      ),
                      SizedBox(height: compact ? 18 : h * 0.05),
                      FadeInUp(
                        delayMs: 120,
                        child: SizedBox(
                          width: compact ? 64 : 84,
                          height: compact ? 72 : 94,
                          child: const CustomPaint(painter: ArchLogoPainter()),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FadeInUp(
                        delayMs: 220,
                        child: Column(children: [
                          Text(parts.first.toLowerCase(),
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: compact ? 46 : 58,
                                  height: 1.05,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.2,
                                  color: AppColors.cream)),
                          if (parts.length > 1)
                            Text(parts.last,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.gold)),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 36),
                            child: Text(tr('tagline'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: AppColors.mist.withValues(alpha: 0.65))),
                          ),
                        ]),
                      ),
                      // Mosque skyline with a soft reflection.
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 130),
                          child: Column(children: [
                            const Spacer(),
                            SizedBox(
                              height: compact ? 110 : 140,
                              width: double.infinity,
                              child: const CustomPaint(
                                painter: MosqueSkylinePainter(
                                  color: Color(0xFF070F26),
                                  windowColor: AppColors.goldLight,
                                  topGlow: AppColors.dusk3,
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: 0.18,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.diagonal3Values(1, -1, 1),
                                child: SizedBox(
                                  height: compact ? 26 : 36,
                                  width: double.infinity,
                                  child: const CustomPaint(
                                    painter: MosqueSkylinePainter(
                                      color: Color(0xFF070F26),
                                      windowColor: AppColors.goldLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(32, 18, 32, 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: GoldButton(
                            onPressed: _busy ? null : _guest,
                            child: _busy
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: AppColors.navy900))
                                : Text(tr('get_started')),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (_) => const AuthSheet(register: false),
                                ),
                        child: Text(tr('sign_in'),
                            style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 18,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.gold)),
                      ),
                      SizedBox(height: compact ? 8 : 20),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class AuthSheet extends ConsumerStatefulWidget {
  final bool register;
  const AuthSheet({super.key, required this.register});
  @override
  ConsumerState<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends ConsumerState<AuthSheet> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _register = widget.register;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _forgot() async {
    final tr = ref.read(trProvider);
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() {
        _error = tr('enter_email_first');
        _info = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepoProvider).resetPassword(email);
      if (mounted) setState(() => _info = tr('reset_sent').replaceAll('{e}', email));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = '${tr('reset_error')} (${e.code})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final tr = ref.read(trProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(authRepoProvider);
      if (_register) {
        await repo.register(_email.text, _pass.text);
      } else {
        await repo.signIn(_email.text, _pass.text);
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = '${tr('login_error')} (${e.code})');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: SizedBox(
                width: 44,
                height: 50,
                child: CustomPaint(painter: ArchLogoPainter())),
          ),
          const SizedBox(height: 12),
          Text(_register ? tr('sign_up') : tr('sign_in'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface)),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
                labelText: tr('email'),
                prefixIcon: const Icon(Icons.alternate_email_rounded)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: InputDecoration(
                labelText: tr('password'),
                prefixIcon: const Icon(Icons.lock_outline_rounded)),
          ),
          if (!_register)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy ? null : _forgot,
                child: Text(tr('forgot_password')),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!, style: const TextStyle(color: AppColors.bad)),
          ],
          if (_info != null) ...[
            const SizedBox(height: 4),
            Text(_info!, style: const TextStyle(color: AppColors.ok)),
          ],
          const SizedBox(height: 16),
          GoldButton(
            onPressed: _busy ? null : _submit,
            child: Text(_register ? tr('sign_up') : tr('sign_in')),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _busy ? null : () => setState(() => _register = !_register),
            child: Text(_register ? tr('have_account') : tr('no_account')),
          ),
        ],
      ),
    );
  }
}
