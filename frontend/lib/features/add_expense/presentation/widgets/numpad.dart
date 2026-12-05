import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// 4x3 numpad. Layout: 1-9, then [. 0 ⌫]; every key is the same flat tile.
class Numpad extends StatelessWidget {
  final ValueChanged<int> onDigit;
  final VoidCallback onDot;
  final VoidCallback onBackspace;

  const Numpad({
    super.key,
    required this.onDigit,
    required this.onDot,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      crossAxisCount: 3,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.3,
      children: [
        for (var n = 1; n <= 9; n++)
          _Key.digit(n: n, onTap: () => _tapDigit(n)),
        _Key.dot(onTap: _tapDot),
        _Key.digit(n: 0, onTap: () => _tapDigit(0)),
        _Key.backspace(onTap: _tapBackspace),
      ],
    );
  }

  void _tapDigit(int n) {
    HapticFeedback.lightImpact();
    onDigit(n);
  }

  void _tapDot() {
    HapticFeedback.lightImpact();
    onDot();
  }

  void _tapBackspace() {
    HapticFeedback.lightImpact();
    onBackspace();
  }
}

class _Key extends StatelessWidget {
  final String label;
  final bool isBackspace;
  final VoidCallback onTap;

  const _Key._({
    required this.label,
    required this.onTap,
    this.isBackspace = false,
  });

  factory _Key.digit({required int n, required VoidCallback onTap}) =>
      _Key._(label: '$n', onTap: onTap);
  factory _Key.dot({required VoidCallback onTap}) =>
      _Key._(label: '.', onTap: onTap);
  factory _Key.backspace({required VoidCallback onTap}) =>
      _Key._(label: '⌫', onTap: onTap, isBackspace: true);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isBackspace
          ? 'Delete last digit'
          : label == '.'
          ? 'Decimal point'
          : label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Center(
            child: isBackspace
                ? Icon(Icons.backspace_outlined, size: 24, color: AppColors.ink)
                : Text(
                    label,
                    style: AppTextStyles.titleL.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
