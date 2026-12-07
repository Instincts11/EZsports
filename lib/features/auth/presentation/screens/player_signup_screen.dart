import 'package:dio/dio.dart';
import 'package:ezsports/core/auth/auth_session.dart';
import 'package:ezsports/core/constants/app_colors.dart';
import 'package:ezsports/core/constants/app_strings.dart';
import 'package:ezsports/features/auth/data/models/user_model.dart';
import 'package:ezsports/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:ezsports/features/auth/presentation/widgets/dob_picker.dart';
import 'package:ezsports/features/auth/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class PlayerSignupScreen extends ConsumerStatefulWidget {
  const PlayerSignupScreen({super.key});

  @override
  ConsumerState<PlayerSignupScreen> createState() => _PlayerSignupScreenState();
}

class _Step {
  const _Step(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

const List<_Step> _steps = <_Step>[
  _Step('Your account', 'The email and password you will sign in with.', Icons.lock_outline_rounded),
  _Step('About the player', 'So coaches know who is joining the squad.', Icons.sports_soccer_rounded),
  _Step('Guardian & health', 'Who to call, and anything the coach should know.', Icons.health_and_safety_outlined),
];

const List<String> _months = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class _PlayerSignupScreenState extends ConsumerState<PlayerSignupScreen> {
  static const Color _accent = AppColors.playerAccent;
  static const Color _fill = AppColors.playerCardAlt;

  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirmPassword = TextEditingController();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _dob = TextEditingController();
  final TextEditingController _mobile = TextEditingController();
  final TextEditingController _guardian = TextEditingController();
  final TextEditingController _guardianMobile = TextEditingController();
  final TextEditingController _emergency = TextEditingController();
  final TextEditingController _allergies = TextEditingController();
  String? _gender;
  DateTime? _dobDate;
  String? _blood;

  int _step = 0;
  bool _loading = false;
  String? _error;

  late final List<TextEditingController> _controllers = <TextEditingController>[
    _email,
    _password,
    _confirmPassword,
    _firstName,
    _lastName,
    _dob,
    _mobile,
    _guardian,
    _guardianMobile,
    _emergency,
    _allergies,
  ];

  @override
  void initState() {
    super.initState();
    for (final TextEditingController controller in _controllers) {
      controller.addListener(_clearError);
    }
  }

  /// The error goes away as soon as the user changes anything.
  void _clearError() {
    if (_error != null && !_loading) {
      setState(() => _error = null);
    }
  }

  @override
  void dispose() {
    for (final TextEditingController controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The problem with the current step, or null when it can move on.
  String? _problem() {
    switch (_step) {
      case 0:
        if (!_email.text.trim().contains('@')) {
          return 'Enter a valid email address.';
        }
        if (_password.text.trim().length < 6) {
          return 'Password must be at least 6 characters.';
        }
        if (_password.text.trim() != _confirmPassword.text.trim()) {
          return 'Passwords do not match.';
        }
        return null;
      case 1:
        if (_firstName.text.trim().isEmpty) {
          return "Enter the player's first name.";
        }
        if (!isPhoneNumber(_mobile.text)) {
          return 'Player mobile must be exactly 10 digits.';
        }
        return null;
      default:
        if (_guardian.text.trim().isEmpty) {
          return "Enter the guardian's name.";
        }
        if (!isPhoneNumber(_guardianMobile.text)) {
          return "Guardian mobile must be exactly 10 digits.";
        }
        if (_emergency.text.trim().isNotEmpty && !isPhoneNumber(_emergency.text)) {
          return 'Emergency contact must be exactly 10 digits, or leave it empty.';
        }
        return null;
    }
  }

  void _next() {
    final String? problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    FocusScope.of(context).unfocus();
    if (_step < _steps.length - 1) {
      setState(() {
        _step += 1;
        _error = null;
      });
      return;
    }
    _submit();
  }

  void _back() {
    if (_step == 0) {
      context.go('/login');
      return;
    }
    setState(() {
      _step -= 1;
      _error = null;
    });
  }

  Future<void> _pickDob() async {
    FocusScope.of(context).unfocus();
    final DateTime? picked = await showDobPicker(context, initial: _dobDate);
    if (picked != null) {
      _dobDate = picked;
      _dob.text = '${picked.day} ${_months[picked.month - 1]} ${picked.year}';
    }
  }

  String? _text(TextEditingController controller) {
    final String value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final UserModel user = await ref.read(authRepositoryProvider).signup(
        <String, dynamic>{
          'email': _email.text.trim(),
          'password': _password.text.trim(),
          'first_name': _firstName.text.trim(),
          'last_name': _lastName.text.trim(),
          'dob': _text(_dob),
          'gender': _gender,
          'mobile': _mobile.text.trim(),
          'emergency_contact': _text(_emergency),
          'guardian_name': _guardian.text.trim(),
          'guardian_mobile': _guardianMobile.text.trim(),
          'blood_group': _blood,
          'allergies': _text(_allergies),
        },
      );
      await AuthSession.save(token: user.accessToken, role: user.role);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome to the academy! Your account is ready.')),
      );
      context.go('/player/home');
    } on DioException catch (error) {
      if (!mounted) {
        return;
      }
      final String message = apiErrorMessage(error, 'Could not create the account. Check your connection and try again.');
      setState(() {
        _error = message;
        // An email or mobile that is already taken is fixed on an earlier step.
        if (message.contains('email')) {
          _step = 0;
        } else if (message.contains('mobile is already')) {
          _step = 1;
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<Widget> _fields() {
    switch (_step) {
      case 0:
        return <Widget>[
          AuthField(
            label: AppStrings.email,
            hint: 'you@example.com',
            controller: _email,
            icon: Icons.mail_outline_rounded,
            accent: _accent,
            fill: _fill,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.email],
          ),
          AuthField(
            label: AppStrings.password,
            hint: 'At least 6 characters',
            controller: _password,
            icon: Icons.lock_outline_rounded,
            accent: _accent,
            fill: _fill,
            password: true,
            autofillHints: const <String>[AutofillHints.newPassword],
          ),
          AuthField(
            label: AppStrings.confirmPassword,
            hint: 'Type it again',
            controller: _confirmPassword,
            icon: Icons.lock_reset_rounded,
            accent: _accent,
            fill: _fill,
            password: true,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onSubmitted: (_) => _next(),
          ),
        ];
      case 1:
        return <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: AuthField(
                  label: 'First name *',
                  controller: _firstName,
                  icon: Icons.person_outline_rounded,
                  accent: _accent,
                  fill: _fill,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AuthField(
                  label: 'Last name',
                  controller: _lastName,
                  icon: Icons.badge_outlined,
                  accent: _accent,
                  fill: _fill,
                ),
              ),
            ],
          ),
          AuthField(
            label: 'Date of birth',
            hint: 'Tap to choose',
            controller: _dob,
            icon: Icons.cake_outlined,
            accent: _accent,
            fill: _fill,
            readOnly: true,
            onTap: _pickDob,
          ),
          AuthChoices(
            label: 'Gender',
            options: const <String>['Male', 'Female', 'Other'],
            value: _gender,
            accent: _accent,
            onChanged: (String? value) => setState(() => _gender = value),
          ),
          AuthField(
            label: 'Player mobile *',
            hint: '10-digit number',
            controller: _mobile,
            icon: Icons.phone_iphone_rounded,
            accent: _accent,
            fill: _fill,
            keyboardType: TextInputType.phone,
          ),
        ];
      default:
        return <Widget>[
          AuthField(
            label: 'Guardian name *',
            controller: _guardian,
            icon: Icons.family_restroom_rounded,
            accent: _accent,
            fill: _fill,
          ),
          AuthField(
            label: 'Guardian mobile *',
            hint: '10-digit number',
            controller: _guardianMobile,
            icon: Icons.phone_outlined,
            accent: _accent,
            fill: _fill,
            keyboardType: TextInputType.phone,
          ),
          AuthField(
            label: 'Emergency contact',
            hint: 'Optional',
            controller: _emergency,
            icon: Icons.emergency_outlined,
            accent: _accent,
            fill: _fill,
            keyboardType: TextInputType.phone,
          ),
          AuthChoices(
            label: 'Blood group',
            options: const <String>['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'],
            value: _blood,
            accent: _accent,
            onChanged: (String? value) => setState(() => _blood = value),
          ),
          AuthField(
            label: 'Allergies or medical notes',
            hint: 'Optional',
            controller: _allergies,
            icon: Icons.medical_information_outlined,
            accent: _accent,
            fill: _fill,
            maxLines: 3,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final _Step step = _steps[_step];
    final bool last = _step == _steps.length - 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && !_loading) {
          _back();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.playerBackground,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: _step == 0 ? 'Back to sign in' : 'Previous step',
                      onPressed: _loading ? null : _back,
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.playerCream),
                    ),
                    const Spacer(),
                    Text(
                      'STEP ${_step + 1} OF ${_steps.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: _accent,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: List<Widget>.generate(_steps.length, (int index) {
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 5,
                        margin: EdgeInsets.only(left: index == 0 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: index <= _step ? _accent : AppColors.playerCardAlt,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: ListView(
                    key: ValueKey<int>(_step),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(step.icon, color: _accent),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              step.title,
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                color: AppColors.playerCream,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(step.subtitle, style: const TextStyle(fontSize: 14, color: AppColors.playerMuted, height: 1.35)),
                      const SizedBox(height: 24),
                      ..._fields(),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: AppColors.playerBackground,
                  border: Border(top: BorderSide(color: AppColors.playerCardAlt)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.playerCoral),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(color: AppColors.playerCoral, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    AuthButton(
                      label: last ? AppStrings.createAccount : 'Continue',
                      icon: last ? Icons.check_rounded : Icons.arrow_forward_rounded,
                      loading: _loading,
                      color: _accent,
                      foreground: AppColors.playerBackground,
                      onPressed: _next,
                    ),
                    if (_step == 0)
                      TextButton(
                        onPressed: _loading ? null : () => context.go('/login'),
                        child: const Text(
                          AppStrings.haveAccount,
                          style: TextStyle(fontWeight: FontWeight.w700, color: _accent),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
