import 'package:dio/dio.dart';
import 'package:ezsports/core/auth/auth_session.dart';
import 'package:ezsports/core/constants/app_colors.dart';
import 'package:ezsports/core/constants/app_strings.dart';
import 'package:ezsports/core/widgets/brand_mark.dart';
import 'package:ezsports/features/auth/data/models/user_model.dart';
import 'package:ezsports/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:ezsports/features/auth/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    // The username is the account's email (a registered mobile number also works).
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your username.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final UserModel user = await ref.read(authRepositoryProvider).login(
            identifier: email,
            password: password,
          );
      final String home = AuthSession.homeFor(user.role);
      if (home == '/login') {
        if (mounted) {
          setState(() => _error = 'Admin accounts sign in on the academy desk.');
        }
        return;
      }
      await AuthSession.save(token: user.accessToken, role: user.role);
      if (mounted) {
        context.go(home);
      }
    } on DioException catch (error) {
      if (mounted) {
        setState(() => _error = apiErrorMessage(error, 'Could not sign in. Check your connection and try again.'));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // The page fills the screen exactly, so it stays still. It only scrolls when
      // the keyboard leaves too little room, and never bounces or stretches.
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: <Widget>[
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // The photo takes whatever height the form leaves, but never less than 150.
                  Expanded(
                    child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 150), child: const _Hero()),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                    color: AppColors.background,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Text(
                            'Welcome Back',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textOnDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Enter your credential to login',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 28),
                          _PillField(
                            hint: 'Username',
                            icon: Icons.person_rounded,
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const <String>[AutofillHints.username, AutofillHints.email],
                          ),
                          const SizedBox(height: 12),
                          _PillField(
                            hint: 'Password',
                            icon: Icons.password_rounded,
                            controller: _passwordController,
                            obscure: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const <String>[AutofillHints.password],
                            onSubmitted: (_) => _login(),
                          ),
                          const SizedBox(height: 12),
                          if (_error != null) _ErrorBanner(message: _error!),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                                elevation: 6,
                                shadowColor: AppColors.primary.withValues(alpha: 0.45),
                                shape: const StadiumBorder(),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onPrimary),
                                    )
                                  : const Text('Login', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: TextButton(
                              onPressed: _loading ? null : () => _showForgotPassword(context),
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Text('Dont have an account?', style: TextStyle(color: AppColors.textOnDark)),
                              TextButton(
                                onPressed: _loading ? null : () => context.go('/signup'),
                                child: const Text(
                                  'Sign Up',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// There is no self-service reset: an academy admin sets a new password on the admin desk.
void _showForgotPassword(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.backgroundAlt,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (BuildContext context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Icon(Icons.lock_reset_rounded, size: 40, color: AppColors.primary),
            const SizedBox(height: 12),
            const Text(
              'Forgot password?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textOnDark),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask your academy admin to set a new password for you. '
              'Sign in with it, then change it from your Profile.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A rounded login field with the icon inside and the hint as its only label.
class _PillField extends StatelessWidget {
  const _PillField({
    required this.hint,
    required this.icon,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
  });

  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textOnDark),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 16, color: AppColors.textMuted),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Icon(icon, size: 22, color: AppColors.textMuted),
        ),
        filled: true,
        fillColor: AppColors.searchField,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: shape,
        enabledBorder: shape,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(child: Image.asset('assets/images/football-field-lights.jpg', fit: BoxFit.cover)),
        const Positioned.fill(
            child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0x6612110F), Color(0x3312110F), Color(0xF212110F)],
              stops: <double>[0, 0.5, 1],
            ),
          ),
        )),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const BrandMark(),
                const Spacer(),
                const Text(
                  AppStrings.loginTitle,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: AppColors.textOnDark,
                  ),
                ),
                Text(
                  AppStrings.academyName.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.2,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        // The rounded top of the form panel, drawn over the bottom of the photo.
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.textOnDark, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
