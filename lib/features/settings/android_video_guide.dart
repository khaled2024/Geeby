import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';

/// Interactive animated video-like walkthrough showing exact Android setup steps
/// (Notification Access + Battery Unrestricted for Samsung / Xiaomi / Oppo).
class AndroidSetupVideoGuideSheet extends StatefulWidget {
  const AndroidSetupVideoGuideSheet({super.key});

  @override
  State<AndroidSetupVideoGuideSheet> createState() =>
      _AndroidSetupVideoGuideSheetState();
}

class _AndroidSetupVideoGuideSheetState
    extends State<AndroidSetupVideoGuideSheet>
    with SingleTickerProviderStateMixin {
  static const _sceneDuration = Duration(milliseconds: 3600);
  static const _totalScenes = 4;

  late final AnimationController _sceneProgress;
  int _scene = 0;
  bool _isPlaying = true;
  Timer? _autoTimer;

  static const _captions = [
    (
      title: '1. افتح "الوصول إلى الإشعارات" وفعّل جيبي',
      desc: 'ابحث عن "جيبي" في القائمة وفعّل السويتش بجانبه.',
    ),
    (
      title: '2. اضغط "سماح" (Allow)',
      desc: 'جيبي يقرأ إشعارات البنوك المصرية وInstaPay فقط بخصوصية تامة.',
    ),
    (
      title: '3. استثناء توفير البطارية (مهم جداً)',
      desc: 'اختر "غير مقيد" (Unrestricted) لأجهزة Samsung وXiaomi وOppo.',
    ),
    (
      title: '4. تم! التتبع التلقائي شغال في الخلفية',
      desc: 'أي إشعار من InstaPay أو البنك هيتسجل تلقائياً حتى لو التطبيق مقفول.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _sceneProgress = AnimationController(
      vsync: this,
      duration: _sceneDuration,
    );
    _startScene(0);
  }

  void _startScene(int index) {
    _autoTimer?.cancel();
    setState(() => _scene = index % _totalScenes);
    _sceneProgress
      ..reset()
      ..forward();
    if (_isPlaying) {
      _autoTimer = Timer(_sceneDuration, () {
        if (mounted && _isPlaying) {
          _startScene((_scene + 1) % _totalScenes);
        }
      });
    }
  }

  void _togglePlay() {
    HapticFeedback.selectionClick();
    setState(() => _isPlaying = !_isPlaying);
    if (_isPlaying) {
      final remainingMs =
          ((1.0 - _sceneProgress.value) * _sceneDuration.inMilliseconds)
              .round()
              .clamp(100, _sceneDuration.inMilliseconds);
      _sceneProgress.forward();
      _autoTimer = Timer(Duration(milliseconds: remainingMs), () {
        if (mounted && _isPlaying) {
          _startScene((_scene + 1) % _totalScenes);
        }
      });
    } else {
      _autoTimer?.cancel();
      _sceneProgress.stop();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _sceneProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final caption = _captions[_scene];

    return LiquidGlassSheetContainer(
      title: 'فيديو شرح التفعيل التلقائي (Android)',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 4-segment story timeline bar
          Row(
            children: List.generate(_totalScenes, (i) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: AnimatedBuilder(
                      animation: _sceneProgress,
                      builder: (_, _) {
                        final val = i < _scene
                            ? 1.0
                            : i == _scene
                                ? _sceneProgress.value
                                : 0.0;
                        return LinearProgressIndicator(
                          value: val,
                          minHeight: 4,
                          backgroundColor: accent.withValues(alpha: 0.16),
                          valueColor: AlwaysStoppedAnimation(accent),
                        );
                      },
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),

          // Animated Android Phone Mockup
          Container(
            width: 248,
            height: 292,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0E111A),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 2.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.24),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: const Color(0xFF151824),
                child: Column(
                  children: [
                    // Android punch-hole camera dot
                    const SizedBox(height: 10),
                    Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        switchInCurve: Curves.easeOutCubic,
                        child: KeyedSubtree(
                          key: ValueKey(_scene),
                          child: _buildScene(_scene, accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: Column(
              key: ValueKey('android_cap_$_scene'),
              children: [
                Text(
                  caption.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  caption.desc,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.65),
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // LTR Media Controls (<<  ||  >>)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LiquidGlassCircleButton(
                  icon: CupertinoIcons.backward_fill,
                  size: 40,
                  iconSize: 16,
                  onTap: () =>
                      _startScene((_scene - 1 + _totalScenes) % _totalScenes),
                ),
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: _togglePlay,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isPlaying
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                LiquidGlassCircleButton(
                  icon: CupertinoIcons.forward_fill,
                  size: 40,
                  iconSize: 16,
                  onTap: () => _startScene((_scene + 1) % _totalScenes),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Direct Android Settings Action Buttons
          Row(
            children: [
              Expanded(
                child: GeebyPrimaryButton(
                  label: 'إذن الإشعارات',
                  icon: CupertinoIcons.bell_fill,
                  onPressed: () {
                    context.read<GeebyCubit>().openNotificationSettings();
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.read<GeebyCubit>().openBatterySettings();
                    Navigator.pop(context);
                  },
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: GeebyColors.sandGold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: GeebyColors.sandGold.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          CupertinoIcons.bolt_fill,
                          size: 18,
                          color: GeebyColors.sandGold,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'البطارية',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: GeebyColors.sandGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScene(int scene, Color accent) {
    return AnimatedBuilder(
      animation: _sceneProgress,
      builder: (context, _) {
        final t = _sceneProgress.value;
        return switch (scene) {
          0 => _AndroidScene1NotifSwitch(t: t, accent: accent),
          1 => _AndroidScene2AllowDialog(t: t, accent: accent),
          2 => _AndroidScene3Battery(t: t, accent: accent),
          _ => _AndroidScene4LiveCapture(t: t, accent: accent),
        };
      },
    );
  }
}

class _AndroidScene1NotifSwitch extends StatelessWidget {
  const _AndroidScene1NotifSwitch({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final enabled = t > 0.45;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notification Access',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: enabled
                  ? accent.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: enabled ? accent : Colors.white12,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icon/geeby_icon.png',
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'جيبي',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 0.78,
                  child: CupertinoSwitch(
                    value: enabled,
                    activeTrackColor: accent,
                    onChanged: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AndroidScene2AllowDialog extends StatelessWidget {
  const _AndroidScene2AllowDialog({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tapped = t > 0.48;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF222638),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.bell_fill,
                size: 24,
                color: GeebyColors.sandGold,
              ),
              const SizedBox(height: 8),
              const Text(
                'السماح لـ جيبي بقراءة إشعارات البنوك؟',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'رفض',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 14),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tapped ? accent : accent.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'سماح (Allow)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AndroidScene3Battery extends StatelessWidget {
  const _AndroidScene3Battery({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final unrestricted = t > 0.42;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Battery • جيبي',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _radioRow('غير مقيد (Unrestricted)', unrestricted, accent),
          const SizedBox(height: 8),
          _radioRow('محسّن (Optimized)', !unrestricted, Colors.white38),
          const SizedBox(height: 8),
          _radioRow('مقيّد (Restricted)', false, Colors.white38),
        ],
      ),
    );
  }

  Widget _radioRow(String title, bool selected, Color color) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected
            ? color.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? color : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            size: 16,
            color: selected ? color : Colors.white38,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AndroidScene4LiveCapture extends StatelessWidget {
  const _AndroidScene4LiveCapture({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final logged = t > 0.45;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(
                  CupertinoIcons.bell_fill,
                  size: 16,
                  color: GeebyColors.sandGold,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'InstaPay: تم تحويل 650 ج.م بنجاح',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AnimatedOpacity(
            opacity: logged ? 1.0 : 0.25,
            duration: const Duration(milliseconds: 300),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: GeebyColors.incomeDark.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.checkmark_alt_circle_fill,
                    size: 16,
                    color: GeebyColors.incomeDark,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'اتسجلت تلقائياً في جيبي ✓',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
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
