import 'package:dio/dio.dart';
import 'package:ezsports/core/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The message the API put in `detail`, or [fallback] when it cannot be reached.
String apiErrorMessage(DioException error, String fallback) {
  final Object? data = error.response?.data;
  final Object? detail = data is Map<String, dynamic> ? data['detail'] : null;
  if (detail is String && detail.isNotEmpty) {
    return detail;
  }
  if (detail is List && detail.isNotEmpty) {
    final Object? first = detail.first;
    if (first is Map<String, dynamic> && first['msg'] is String) {
      return first['msg'] as String;
    }
  }
  return fallback;
}

/// Phone numbers are exactly this many digits.
const int phoneDigits = 10;

/// True when [value] is exactly [phoneDigits] digits.
bool isPhoneNumber(String value) => RegExp('^[0-9]{$phoneDigits}\$').hasMatch(value.trim());

/// A labelled input on a dark surface, with a leading icon and an eye toggle for passwords.
/// A phone field takes digits only, stops at [phoneDigits], and shows how many are typed.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.accent = AppColors.primary,
    this.fill = AppColors.searchField,
    this.hint,
    this.password = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final Color accent;
  final Color fill;
  final String? hint;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final int maxLines;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final bool phone = widget.keyboardType == TextInputType.phone;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              widget.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppColors.textOnDark,
              ),
            ),
          ),
          TextField(
            controller: widget.controller,
            obscureText: widget.password && _hidden,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            autofillHints: widget.autofillHints,
            onSubmitted: widget.onSubmitted,
            onTap: widget.onTap,
            readOnly: widget.readOnly,
            maxLines: widget.password ? 1 : widget.maxLines,
            inputFormatters: phone
                ? <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(phoneDigits),
                  ]
                : null,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textOnDark),
            cursorColor: widget.accent,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w500),
              prefixIcon: Icon(widget.icon, size: 20, color: AppColors.textMuted),
              suffixIcon: widget.password
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    )
                  : phone
                      ? _DigitCount(controller: widget.controller, accent: widget.accent)
                      : null,
              filled: true,
              fillColor: widget.fill,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: widget.accent, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of pill choices, such as Male / Female / Other. Tapping the chosen one clears it.
class AuthChoices extends StatelessWidget {
  const AuthChoices({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.accent = AppColors.primary,
  });

  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppColors.textOnDark,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((String option) {
              final bool selected = option == value;
              return ChoiceChip(
                label: Text(option),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => onChanged(selected ? null : option),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.playerBackground : AppColors.textOnDark,
                ),
                backgroundColor: AppColors.playerCardAlt,
                selectedColor: accent,
                side: BorderSide(color: selected ? accent : Colors.white.withValues(alpha: 0.12)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// A full-width button that shows a spinner and ignores taps while [loading].
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color = AppColors.primary,
    this.foreground = AppColors.onPrimary,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final bool loading;
  final Color color;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foreground,
          disabledBackgroundColor: color.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: foreground),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: foreground)),
                  if (icon != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Icon(icon, size: 20, color: foreground),
                  ],
                ],
              ),
      ),
    );
  }
}

/// "7/10" at the end of a phone field; turns the accent colour once all digits are in.
class _DigitCount extends StatelessWidget {
  const _DigitCount({required this.controller, required this.accent});

  final TextEditingController controller;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (BuildContext context, TextEditingValue value, Widget? child) {
        final int count = value.text.length;
        final bool done = count == phoneDigits;
        return Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (done) ...<Widget>[
                Icon(Icons.check_circle_rounded, size: 16, color: accent),
                const SizedBox(width: 4),
              ],
              Text(
                '$count/$phoneDigits',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: done ? accent : AppColors.textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
