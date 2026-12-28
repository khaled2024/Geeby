import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';

/// Interactive animated video-like walkthrough showing exact iPhone Shortcuts
/// automation steps inside a crisp animated iPhone frame (0 KB video bloat!).
class ShortcutsVideoGuideSheet extends StatefulWidget {
  const ShortcutsVideoGuideSheet({super.key});

  @override
  State<ShortcutsVideoGuideSheet> createState() =>
      _ShortcutsVideoGuideSheetState();
}

class _ShortcutsVideoGuideSheetState extends State<ShortcutsVideoGuideSheet>
    with SingleTickerProviderStateMixin {
  static const _sceneDuration = Duration(milliseconds: 3600);
  static const _totalScenes = 4;

  late final AnimationController _sceneProgress;
  int _scene = 0;
  bool _isPlaying = true;
  Timer? _autoTimer;

  static const _captions = [
    (
      title: '1. افتح تطبيق الاختصارات (Shortcuts)',
      desc: 'ادخل على تبويب Automation من تحت واضغط علامة (+).',
    ),
    (
      title: '2. اختار "رسالة" (Message)',
      desc: 'عشان الاختصار يشتغل أوتوماتيك أول ما توصل رسالة من البنك.',
    ),
    (
      title: '3. اكتب EGP وفعّل "تشغيل فوري"',
      desc: 'في خانة تحتوي على اكتب EGP (أو جنيه) واختار Run Immediately.',
    ),
    (
      title: '4. اختار "تسجيل معاملة في جَيْبي"',
      desc: 'مرّر "المحتوى" (Shortcut Input) لنص الرسالة واضغط تم!',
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
    final accent = GeebyColors.terra(isDark);
    final caption = _captions[_scene];

    return LiquidGlassSheetContainer(
      title: 'فيديو شرح ربط iPhone Shortcuts',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Video Timeline Story Bars (4 segments)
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

          // Animated iPhone Screen Mockup (Video Canvas)
          Container(
            width: 248,
            height: 292,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1917),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: GeebyColors.border(isDark),
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: GeebyColors.emeraldDeep.withValues(alpha: 0.24),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Container(
                color: const Color(0xFF27231F),
                child: Column(
                  children: [
                    // Dynamic Island notch
                    const SizedBox(height: 8),
                    Container(
                      width: 68,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        switchInCurve: Curves.easeOutCubic,
                        child: KeyedSubtree(
                          key: ValueKey(_scene),
                          child: _buildMockupScene(_scene, accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Animated Step Caption
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: Column(
              key: ValueKey('cap_$_scene'),
              children: [
                Text(
                  caption.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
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

          // Video Playback Controls (Always LTR per iOS media player standard: <<  ||  >>)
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

          GeebyPrimaryButton(
            label: 'نسخ رابط الاختصار السريع (geeby://)',
            icon: CupertinoIcons.doc_on_doc_fill,
            onPressed: () {
              Clipboard.setData(
                const ClipboardData(text: 'geeby://ingest?text='),
              );
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMockupScene(int scene, Color accent) {
    return AnimatedBuilder(
      animation: _sceneProgress,
      builder: (context, _) {
        final t = _sceneProgress.value;
        return switch (scene) {
          0 => _Scene1Automation(t: t, accent: accent),
          1 => _Scene2Message(t: t, accent: accent),
          2 => _Scene3FilterAndRun(t: t, accent: accent),
          _ => _Scene4GeebyAction(t: t, accent: accent),
        };
      },
    );
  }
}

/// Pulsing animated touch cursor showing exactly where to tap.
class _TapPulse extends StatelessWidget {
  const _TapPulse({required this.active, required this.color});

  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: active ? 1.15 : 0.75,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.35),
          border: Border.all(color: Colors.white, width: 1.8),
        ),
      ),
    );
  }
}

class _Scene1Automation extends StatelessWidget {
  const _Scene1Automation({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tapPlus = t > 0.50;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Automation',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tapPlus
                          ? accent
                          : Colors.white.withValues(alpha: 0.12),
                    ),
                    child: const Icon(
                      CupertinoIcons.plus,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  if (tapPlus) _TapPulse(active: true, color: GeebyColors.sandGold),
                ],
              ),
            ],
          ),
          const Spacer(),
          Icon(
            CupertinoIcons.bolt_circle_fill,
            size: 46,
            color: accent.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 8),
          Text(
            'تطبيق الاختصارات (Shortcuts)',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11.5,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Icon(
                  CupertinoIcons.square_grid_2x2,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.clock_fill, size: 17, color: accent),
                    Text(
                      'Automation',
                      style: TextStyle(
                        color: accent,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Icon(
                  CupertinoIcons.collections,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Scene2Message extends StatelessWidget {
  const _Scene2Message({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final highlighted = t > 0.35;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'New Automation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _mockRow(CupertinoIcons.alarm_fill, 'Time of Day', Colors.orange, false),
          const SizedBox(height: 8),
          Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: [
              _mockRow(
                CupertinoIcons.chat_bubble_fill,
                'Message (رسالة)',
                const Color(0xFF34C759),
                highlighted,
              ),
              if (highlighted)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: _TapPulse(active: true, color: GeebyColors.sandGold),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _mockRow(CupertinoIcons.mail_solid, 'Email', Colors.blue, false),
        ],
      ),
    );
  }

  Widget _mockRow(IconData icon, String title, Color color, bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: selected
            ? color.withValues(alpha: 0.24)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? color : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Scene3FilterAndRun extends StatelessWidget {
  const _Scene3FilterAndRun({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final typed = t > 0.22 ? (t > 0.40 ? 'EGP' : 'EG') : 'E';
    final runNow = t > 0.55;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'When I get a message',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Message Contains',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 10.5,
                  ),
                ),
                Text(
                  typed,
                  style: TextStyle(
                    color: GeebyColors.sandGold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: runNow
                  ? accent.withValues(alpha: 0.24)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: runNow ? accent : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  runNow
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  size: 16,
                  color: runNow ? accent : Colors.white38,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Run Immediately\n(تشغيل فوري في الخلفية)',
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
        ],
      ),
    );
  }
}

class _Scene4GeebyAction extends StatelessWidget {
  const _Scene4GeebyAction({required this.t, required this.accent});
  final double t;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final done = t > 0.58;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        'assets/icon/geeby_icon.png',
                        width: 22,
                        height: 22,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'تسجيل معاملة في جَيْبي',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'نص الرسالة:  Shortcut Input (المحتوى)',
                    style: TextStyle(
                      color: GeebyColors.sandGold,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AnimatedOpacity(
            opacity: done ? 1.0 : 0.25,
            duration: const Duration(milliseconds: 300),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
                    'تم! التتبع التلقائي جاهز',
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
