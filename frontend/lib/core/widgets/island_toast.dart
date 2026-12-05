import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// What a toast reports: done, a problem, or something to know.
enum IslandTone { success, error, info }

/// App-wide status messages as a "top island": a light pill that drops in
/// under the status bar, so it never covers Save, the tab bar or the add
/// button.
///
/// Motion: the colored icon circle arrives first (drops in and grows on a
/// spring), then opens sideways into the pill and the text fades in. Closing
/// runs the same steps backwards and a little faster. Springs are tuned to a
/// damping ratio just under 1 for a barely-there settle, no wobble. With the
/// system's reduce-motion setting on, it simply fades.
///
/// Call [IslandToast.show] from anywhere; [IslandToastHost] (mounted once
/// above the navigator in `app.dart`) draws it.
abstract final class IslandToast {
  static final GlobalKey<IslandToastHostState> hostKey =
      GlobalKey<IslandToastHostState>();

  static void show(String message, {IslandTone tone = IslandTone.success}) {
    hostKey.currentState?.show(message, tone);
  }
}

class IslandToastHost extends StatefulWidget {
  const IslandToastHost({super.key});

  @override
  State<IslandToastHost> createState() => IslandToastHostState();
}

class _Message {
  final String text;
  final IslandTone tone;
  const _Message(this.text, this.tone);
}

class IslandToastHostState extends State<IslandToastHost>
    with TickerProviderStateMixin {
  // Arrival of the circle (drop + grow) and the opening into a pill.
  late final AnimationController _presence = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _expand = AnimationController.unbounded(
    vsync: this,
  );

  // Near-critical damping: a soft settle with a hint of overshoot.
  static final _arriveSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 0.82,
  );
  static final _openSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: 0.86,
  );

  static const _holdFor = Duration(milliseconds: 2600);

  _Message? _current;
  _Message? _next;
  Timer? _holdTimer;
  bool _closing = false;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void show(String text, IslandTone tone) {
    final msg = _Message(text, tone);
    if (_current == null) {
      _open(msg);
    } else {
      // Interruptible: close what's showing quickly, then open the new one.
      _next = msg;
      _close();
    }
  }

  Future<void> _open(_Message msg) async {
    _holdTimer?.cancel();
    setState(() {
      _current = msg;
      _closing = false;
    });
    if (msg.tone == IslandTone.error) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    if (_reduceMotion) {
      _presence.value = 0;
      _expand.value = 1;
      await _presence.animateTo(1, duration: const Duration(milliseconds: 180));
    } else {
      _presence.value = 0;
      _expand.value = 0;
      // The circle lands, then the pill opens while it settles.
      unawaited(
        _presence.animateWith(SpringSimulation(_arriveSpring, 0, 1, 0)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 170));
      if (!mounted || _current != msg || _closing) return;
      await _expand.animateWith(SpringSimulation(_openSpring, 0, 1, 0));
    }
    if (!mounted || _current != msg || _closing) return;
    _holdTimer = Timer(_holdFor, _close);
  }

  Future<void> _close() async {
    if (_current == null || _closing) return;
    _closing = true;
    _holdTimer?.cancel();

    if (_reduceMotion) {
      await _presence.animateTo(0, duration: const Duration(milliseconds: 140));
    } else {
      // Exit runs faster than entry: fold the pill back into the circle,
      // then lift the circle away.
      await _expand.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInCubic,
      );
      await _presence.animateTo(
        0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeInCubic,
      );
    }
    if (!mounted) return;
    final next = _next;
    _next = null;
    setState(() {
      _current = null;
      _closing = false;
    });
    if (next != null) unawaited(_open(next));
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _presence.dispose();
    _expand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = _current;
    if (msg == null) return const SizedBox.shrink();
    final top = MediaQuery.paddingOf(context).top + 8;

    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: Center(
        child: GestureDetector(
          onTap: _close,
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) < 0) _close();
          },
          child: Semantics(
            liveRegion: true,
            label: msg.text,
            excludeSemantics: true,
            child: AnimatedBuilder(
              animation: Listenable.merge([_presence, _expand]),
              // The host sits above the navigator, outside any Material, so
              // it brings its own for the text styling.
              builder: (context, _) => Material(
                type: MaterialType.transparency,
                child: _Island(
                  message: msg,
                  presence: _presence.value,
                  expand: _expand.value.clamp(0.0, 1.08),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Island extends StatelessWidget {
  final _Message message;
  final double presence;
  final double expand;

  const _Island({
    required this.message,
    required this.presence,
    required this.expand,
  });

  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final (Color dot, IconData icon) = switch (message.tone) {
      IslandTone.success => (AppColors.accent, Icons.check_rounded),
      IslandTone.error => (AppColors.dangerInk, Icons.priority_high_rounded),
      IslandTone.info => (AppColors.primaryInk, Icons.info_outline_rounded),
    };
    final open = expand.clamp(0.0, 1.0);
    // Text arrives once the pill is mostly open, and leaves first on close.
    final textOpacity = ((open - 0.55) / 0.45).clamp(0.0, 1.0);

    return Opacity(
      opacity: presence.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1 - presence) * -18),
        child: Transform.scale(
          scale: 0.6 + 0.4 * presence,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _height),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_height / 2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // The pill's ground fades up as it opens, so the closed
                  // state is the colored circle alone.
                  color: AppColors.ink.withValues(alpha: open),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 28,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: expand < 0 ? 0 : expand,
                  child: SizedBox(
                    height: _height,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: EdgeInsets.all(6 * open),
                          child: Container(
                            width: _height - 12 * open,
                            height: _height - 12 * open,
                            decoration: BoxDecoration(
                              color: dot,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              size: 18,
                              color: AppColors.onBlock,
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: textOpacity,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4, right: 18),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 120,
                              ),
                              child: Text(
                                message.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelStrong.copyWith(
                                  color: AppColors.onBlock,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
