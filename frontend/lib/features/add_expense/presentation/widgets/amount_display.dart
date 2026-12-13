import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/money.dart';
import '../../../../core/models/category.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/category_avatar.dart';
import '../../domain/amount_input.dart';

/// The amount as a solid color block: violet until a category is picked, then
/// that category's color, so the choice reads as confirmed at a glance.
///
/// Top row: the category badge (or "Pick a category"). Middle: the amount, a
/// real text field on the phone's number keyboard, focused when the screen
/// opens. Bottom: [impact] — what this expense does to the month (optional).
class AmountDisplay extends StatefulWidget {
  /// The stored amount ("0" when empty). The field follows it when it changes
  /// from outside, e.g. the form reset after "Add another".
  final String value;
  final Category? category;

  /// One line under the amount, e.g. "Leaves $1,826.01 · about $70 a day".
  final String? impact;

  /// The day it was paid; null means today.
  final DateTime? date;
  final VoidCallback onPickDate;

  /// Whether to open the keyboard right away.
  final bool autofocus;

  final ValueChanged<String> onChanged;

  const AmountDisplay({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onPickDate,
    this.date,
    this.autofocus = true,
    this.category,
    this.impact,
  });

  @override
  State<AmountDisplay> createState() => _AmountDisplayState();
}

class _AmountDisplayState extends State<AmountDisplay> {
  late final TextEditingController _text = TextEditingController(
    text: widget.value == '0' ? '' : widget.value,
  );
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(AmountDisplay old) {
    super.didUpdateWidget(old);
    final typed = AmountInput.parse(AmountInput.normalize(_text.text));
    if (typed != AmountInput.parse(widget.value)) {
      _text.text = widget.value == '0' ? '' : widget.value;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final impact = widget.impact;
    final fill = cat?.colorValue ?? AppColors.primary;
    final fg = AppColors.onFill(fill);
    final style = AppTextStyles.moneyDisplay(size: 56, color: fg);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          cat == null
                              ? Icons.touch_app_rounded
                              : kCategoryIcons[cat.key] ?? Icons.label_rounded,
                          size: 14,
                          color: fg,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            cat?.label ?? 'Pick a category',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelStrong.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _DateButton(
                  date: widget.date,
                  color: fg,
                  onTap: widget.onPickDate,
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Tapping anywhere on the block brings the keyboard back.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.requestFocus,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: IntrinsicWidth(
                      child: TextField(
                        controller: _text,
                        focusNode: _focus,
                        autofocus: widget.autofocus,
                        onChanged: widget.onChanged,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [AmountInput.formatter],
                        textInputAction: TextInputAction.done,
                        style: style,
                        cursorColor: fg,
                        cursorWidth: 3,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: '0',
                          hintStyle: style.copyWith(
                            color: fg.withValues(alpha: 0.45),
                          ),
                          semanticCounterText: '',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    kCurrencySymbol,
                    style: AppTextStyles.moneyDisplay(size: 26, color: fg),
                  ),
                ],
              ),
            ),
            if (impact != null) ...[
              const SizedBox(height: 6),
              Text(
                impact,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Today", "Yesterday" or "Dec 5", with a tap to change it.
class _DateButton extends StatelessWidget {
  final DateTime? date;
  final Color color;
  final VoidCallback onTap;
  const _DateButton({
    required this.date,
    required this.color,
    required this.onTap,
  });

  String get _label {
    final now = DateTime.now();
    final day = date ?? now;
    final daysAgo = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
    return switch (daysAgo) {
      0 => 'Today',
      1 => 'Yesterday',
      _ =>
        (day.year == now.year ? DateFormat.MMMd() : DateFormat.yMMMd()).format(
          day,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Date, $_label',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _label,
                  style: AppTextStyles.label.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(Icons.expand_more_rounded, size: 18, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
