import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/receipt.dart';

/// The two ways to start from a receipt, offered while the form is empty.
class ReceiptButtons extends StatelessWidget {
  final VoidCallback onScan;
  final VoidCallback onChoose;
  const ReceiptButtons({
    super.key,
    required this.onScan,
    required this.onChoose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _BigButton(
            icon: Icons.document_scanner_outlined,
            label: 'Scan receipt',
            filled: true,
            onTap: onScan,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _BigButton(
            icon: Icons.photo_outlined,
            label: 'From photos',
            onTap: onChoose,
          ),
        ),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _BigButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.onAccent : AppColors.ink;
    return Semantics(
      button: true,
      child: Material(
        color: filled ? AppColors.accent : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: filled
              ? BorderSide.none
              : BorderSide(color: AppColors.border, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelStrong.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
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

/// Takes the form's place for the couple of seconds the photo is being read.
class ReceiptReading extends StatelessWidget {
  final Uint8List photo;
  final VoidCallback onCancel;
  const ReceiptReading({
    super.key,
    required this.photo,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final inset = pageInsetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _ScanLine(child: _Photo(photo, cacheWidth: 900)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Semantics(
            liveRegion: true,
            child: Text(
              'Reading your receipt',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleM.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Finding the total, the shop and the date',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMid),
          ),
          const SizedBox(height: 20),
          _BigButton(
            icon: Icons.edit_outlined,
            label: 'Type it instead',
            onTap: onCancel,
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final Uint8List bytes;
  final int cacheWidth;
  final BoxFit fit;
  const _Photo(
    this.bytes, {
    required this.cacheWidth,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) => Image.memory(
    bytes,
    fit: fit,
    cacheWidth: cacheWidth,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

/// A line that sweeps over [child] while it is being read.
class _ScanLine extends StatefulWidget {
  final Widget child;
  const _ScanLine({required this.child});

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.value = 0.5;
    } else {
      _sweep.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _sweep,
            builder: (_, line) => Align(
              alignment: Alignment(
                0,
                Curves.easeInOut.transform(_sweep.value) * 1.8 - 0.9,
              ),
              child: line,
            ),
            child: Container(height: 4, color: AppColors.accent),
          ),
        ),
      ],
    );
  }
}

/// Says why a photo gave nothing, and what to do next. Typing always works.
class ReceiptProblemView extends StatelessWidget {
  final ReceiptProblem problem;
  final VoidCallback onTakeAgain;
  final VoidCallback onRetry;
  final VoidCallback onType;
  const ReceiptProblemView({
    super.key,
    required this.problem,
    required this.onTakeAgain,
    required this.onRetry,
    required this.onType,
  });

  @override
  Widget build(BuildContext context) {
    final inset = pageInsetOf(context);
    final (icon, title, detail) = switch (problem) {
      ReceiptProblem.unreadable => (
        Icons.document_scanner_outlined,
        'We could not read this',
        'Lay the receipt flat in good light, with the total in the picture.',
      ),
      ReceiptProblem.offline => (
        Icons.cloud_off_rounded,
        'No connection',
        'Reading a receipt needs the internet. You can still type the expense '
            'and it will sync later.',
      ),
      ReceiptProblem.unavailable => (
        Icons.hourglass_empty_rounded,
        'Reading is not working right now',
        'Try again in a moment, or type the expense.',
      ),
      ReceiptProblem.dailyLimit => (
        Icons.hourglass_empty_rounded,
        'That is 50 receipts today',
        'You can scan again tomorrow. Typing still works.',
      ),
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppColors.categories['subscriptions']!.color,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Icon(icon, size: 40, color: AppColors.onBlock),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.titleM.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 15,
                          color: AppColors.inkMid,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (problem == ReceiptProblem.unreadable)
            _BigButton(
              icon: Icons.photo_camera_outlined,
              label: 'Take it again',
              filled: true,
              onTap: onTakeAgain,
            )
          else if (problem != ReceiptProblem.dailyLimit)
            _BigButton(
              icon: Icons.refresh_rounded,
              label: 'Try again',
              filled: true,
              onTap: onRetry,
            ),
          const SizedBox(height: 10),
          _BigButton(
            icon: Icons.edit_outlined,
            label: 'Type it instead',
            onTap: onType,
          ),
        ],
      ),
    );
  }
}

/// Above the filled form: the photo, and the choice of total when there is one.
class ReceiptSummary extends StatelessWidget {
  final ReceiptDone receipt;

  /// The amount in the form now.
  final double amount;
  final ValueChanged<double> onAmount;
  final VoidCallback onRetake;
  const ReceiptSummary({
    super.key,
    required this.receipt,
    required this.amount,
    required this.onAmount,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    final options = receipt.scan.options;
    final unsure = options.isNotEmpty;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 44,
                  height: 52,
                  child: _Photo(
                    receipt.photo,
                    cacheWidth: 150,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unsure ? 'More than one total' : 'Read from your receipt',
                      style: AppTextStyles.labelStrong.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unsure
                          ? 'Which one did you pay?'
                          : 'Change anything that looks wrong',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.inkMid,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onRetake,
                child: Text(
                  'Retake',
                  style: AppTextStyles.labelStrong.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (unsure) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (i, o) in options.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _TotalOption(
                    label: o.label,
                    amount: o.amount,
                    selected: o.amount == amount,
                    onTap: () => onAmount(o.amount),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _TotalOption extends StatelessWidget {
  final String label;
  final double amount;
  final bool selected;
  final VoidCallback onTap;
  const _TotalOption({
    required this.label,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.surface,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatMoney(amount),
                    style: AppTextStyles.labelStrong.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(color: AppColors.inkMid),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
