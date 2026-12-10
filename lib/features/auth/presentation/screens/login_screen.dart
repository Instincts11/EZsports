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
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: _FieldBackdrop()),
          SafeArea(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: <Widget>[
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const _BrandRow(),
                            const Spacer(),
                            const SizedBox(height: 32),
                            const Text(
                              'SIGN IN',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.4,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // One line on every phone: it shrinks a little rather than wrap.
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Welcome back to the pitch.',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 26,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textOnDark,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Use your email or registered mobile number.',
                              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 32),
                            _LabeledField(
                              label: 'Email or mobile',
                              hint: 'you@example.com',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const <String>[AutofillHints.username, AutofillHints.email],
                            ),
                            const SizedBox(height: 18),
                            _LabeledField(
                              label: 'Password',
                              hint: 'Your password',
                              controller: _passwordController,
                              password: true,
                              textInputAction: TextInputAction.done,
                              autofillHints: const <String>[AutofillHints.password],
                              onSubmitted: (_) => _login(),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _loading ? null : () => _showForgotPassword(context),
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                                child: const Text(
                                  'Forgot password?',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_error != null) _ErrorBanner(message: _error!),
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onPrimary),
                                      )
                                    : const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: <Widget>[
                                          Text('Sign in', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                                          SizedBox(width: 10),
                                          Icon(Icons.arrow_forward_rounded, size: 20),
                                        ],
                                      ),
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 28),
                            const Divider(color: AppColors.navBorder, height: 1),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                const Text('New to the academy?', style: TextStyle(color: AppColors.textMuted)),
                                TextButton(
                                  onPressed: _loading ? null : () => context.go('/signup'),
                                  child: const Text(
                                    'Create an account',
                                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

/// The academy's mark and name, shown at the top of the page.
class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const BrandMark(),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              AppStrings.loginTitle,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
                color: AppColors.textOnDark,
              ),
            ),
            Text(
              AppStrings.academyName.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A field with its label above it. A password field gets a show/hide button.
class _LabeledField extends StatefulWidget {
  const _LabeledField({
    required this.label,
    required this.hint,
    required this.controller,
    this.password = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<_LabeledField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textOnDark),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          obscureText: widget.password && _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onSubmitted: widget.onSubmitted,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textOnDark),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: TextStyle(fontSize: 15, color: AppColors.textMuted.withValues(alpha: 0.7)),
            filled: true,
            fillColor: AppColors.backgroundAlt,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            suffixIcon: widget.password
                ? IconButton(
                    onPressed: () => setState(() => _hidden = !_hidden),
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 21,
                      color: AppColors.textMuted,
                    ),
                  )
                : null,
            border: border(AppColors.navBorder, 1),
            enabledBorder: border(AppColors.navBorder, 1),
            focusedBorder: border(AppColors.primary, 1.4),
          ),
        ),
      ],
    );
  }
}

/// The football field photo behind the page, darkest on the left so the text
/// stays readable, and darker towards the bottom where the form sits.
class _FieldBackdrop extends StatelessWidget {
  const _FieldBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Image.asset(
          'assets/images/football-field-lights.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0.3, 0),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: <Color>[Color(0xF712110F), Color(0xCC12110F), Color(0x6612110F)],
              stops: <double>[0, 0.45, 1],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0x0012110F), Color(0x0012110F), Color(0xE612110F)],
              stops: <double>[0, 0.45, 1],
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
