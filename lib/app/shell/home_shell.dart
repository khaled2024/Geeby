import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/services/parser/parsed_transaction.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/features/assistant/ask_ai_sheet.dart';
import 'package:geeby/features/insights/insights_tab.dart';
import 'package:geeby/features/settings/settings_tab.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';
import 'package:geeby/features/transactions/quick_add_sheet.dart';
import 'package:geeby/features/transactions/transactions_tab.dart';
import 'package:geeby/features/voice/voice_quick_add_sheet.dart';
import 'package:geeby/features/dashboard/dashboard_tab.dart';

part 'widgets/home_shell_widgets.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  int _previousTabIndex = 0;
  String? _toastMessage;
  Timer? _toastTimer;
  late final AnimationController _dialCtrl;
  bool _dialOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dialCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 220),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingShortcutAction();
      context.read<GeebyCubit>().syncHomeWidget();
    });
  }

  void _toggleDial() {
    HapticFeedback.lightImpact();
    setState(() => _dialOpen = !_dialOpen);
    if (_dialOpen) {
      _dialCtrl.forward();
    } else {
      _dialCtrl.reverse();
    }
  }

  void _closeDial() {
    if (!_dialOpen) return;
    setState(() => _dialOpen = false);
    _dialCtrl.reverse();
  }

  Future<void> _checkPendingShortcutAction() async {
    if (!mounted) return;
    final action =
        await context.read<GeebyCubit>().consumePendingShortcutAction();
    if (!mounted || action == null) return;
    if (action == 'paste_sms') {
      _openQuickAdd(initialTab: 0);
    } else if (action == 'quick_add') {
      _openQuickAdd(initialTab: 1);
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _dialCtrl.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<GeebyCubit>()
        ..refreshPlatformStatus()
        ..drainNativeQueue()
        ..checkClipboardForTransaction()
        ..syncHomeWidget();
      _checkPendingShortcutAction();
    }
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toastMessage = message);
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  void _openQuickAdd({int initialTab = 0}) {
    HapticFeedback.lightImpact();
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: QuickAddSheet(initialTab: initialTab),
      ),
    );
  }

  void _openVoiceAdd() {
    HapticFeedback.mediumImpact();
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: VoiceQuickAddSheet(
          onFallbackToPaste: () => _openQuickAdd(initialTab: 0),
        ),
      ),
    );
  }

  void _openAskAi() {
    HapticFeedback.lightImpact();
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: const AskAiSheet(),
      ),
    );
  }

  void _selectTab(int index) {
    _closeDial();
    if (_tabIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _previousTabIndex = _tabIndex;
      _tabIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final movingForward = _tabIndex >= _previousTabIndex;

    return BlocListener<GeebyCubit, GeebyState>(
      listenWhen: (prev, curr) =>
          curr.lastStatusMessage != null &&
          curr.lastStatusMessage != prev.lastStatusMessage,
      listener: (context, state) {
        final msg = state.lastStatusMessage;
        if (msg != null) {
          _showToast(msg);
          context.read<GeebyCubit>().clearStatusMessage();
        }
      },
      child: LiquidGlassBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
              children: [
                // Smooth directional slide + fade + subtle scale transition per tab
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final dirSign = s.isEnglish ? 1.0 : -1.0;
                    final slideIn = Tween<Offset>(
                      begin: Offset(
                        (movingForward ? 0.05 : -0.05) * dirSign,
                        0,
                      ),
                      end: Offset.zero,
                    ).animate(animation);
                    final scaleIn = Tween<double>(
                      begin: 0.985,
                      end: 1.0,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: slideIn,
                        child: ScaleTransition(
                          scale: scaleIn,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_tabIndex),
                    child: switch (_tabIndex) {
                      0 => DashboardTab(
                          onOpenTransactions: () => _selectTab(1),
                          onOpenSmartPaste: () => _openQuickAdd(initialTab: 0),
                          onOpenManualAdd: () => _openQuickAdd(initialTab: 1),
                          onOpenAskAi: _openAskAi,
                        ),
                      1 => const TransactionsTab(),
                      2 => const InsightsTab(),
                      _ => const SettingsTab(),
                    },
                  ),
                ),

                // Dynamic Island-style Liquid Glass Top Toast
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutBack,
                  top: _toastMessage != null
                      ? MediaQuery.of(context).padding.top + 8
                      : -90,
                  left: 20,
                  right: 20,
                  child: IgnorePointer(
                    ignoring: _toastMessage == null,
                    child: Center(
                      child: _toastMessage == null
                          ? const SizedBox.shrink()
                          : DynamicGlassToast(
                              message: _toastMessage!,
                              onDismiss: () =>
                                  setState(() => _toastMessage = null),
                            ),
                    ),
                  ),
                ),

                // Calm iOS Auto Clipboard Detection Banner
                BlocBuilder<GeebyCubit, GeebyState>(
                  buildWhen: (p, c) =>
                      p.clipboardSuggestion != c.clipboardSuggestion,
                  builder: (context, state) {
                    final suggestion = state.clipboardSuggestion;
                    if (suggestion == null) return const SizedBox.shrink();
                    return Positioned(
                      top: MediaQuery.of(context).padding.top +
                          (_toastMessage != null ? 64 : 8),
                      left: 16,
                      right: 16,
                      child: _SmartClipboardBanner(
                        suggestion: suggestion,
                        onAccept: () {
                          HapticFeedback.lightImpact();
                          context
                              .read<GeebyCubit>()
                              .acceptClipboardSuggestion();
                        },
                        onDismiss: () {
                          HapticFeedback.selectionClick();
                          context
                              .read<GeebyCubit>()
                              .dismissClipboardSuggestion();
                        },
                      ),
                    );
                  },
                ),

                // Warm Frosted Scrim behind Dock & Radial Fan Arc when open
                AnimatedBuilder(
                  animation: _dialCtrl,
                  builder: (_, _) {
                    final v = _dialCtrl.value;
                    if (v <= 0.01) {
                      return const SizedBox.shrink();
                    }
                    return Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _closeDial,
                        child: BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: 4.5 * v,
                            sigmaY: 4.5 * v,
                          ),
                          child: ColoredBox(
                            color: const Color(0xFF141210)
                                .withValues(alpha: (isDark ? 0.42 : 0.28) * v),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Floating Glass Pill Dock (4 tabs) + Separate + Orb at the end
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: math.max(16.0, MediaQuery.of(context).padding.bottom + 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: LiquidGlassCard(
                          borderRadius: 32,
                          blur: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 5,
                          ),
                          tintColor: GeebyColors.card(isDark),
                          borderColor: GeebyColors.border(isDark),
                          shadowOpacity: isDark ? 0.30 : 0.06,
                          child: SizedBox(
                            height: 52,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _DockItem(
                                  icon: _tabIndex == 0
                                      ? CupertinoIcons.house_fill
                                      : CupertinoIcons.house,
                                  label: s.navHome,
                                  active: _tabIndex == 0,
                                  onTap: () => _selectTab(0),
                                ),
                                _DockItem(
                                  icon: _tabIndex == 1
                                      ? CupertinoIcons.doc_text_fill
                                      : CupertinoIcons.doc_text,
                                  label: s.navTransactions,
                                  active: _tabIndex == 1,
                                  onTap: () => _selectTab(1),
                                ),
                                _DockItem(
                                  icon: _tabIndex == 2
                                      ? CupertinoIcons.chart_pie_fill
                                      : CupertinoIcons.chart_pie,
                                  label: s.navInsights,
                                  active: _tabIndex == 2,
                                  onTap: () => _selectTab(2),
                                ),
                                _DockItem(
                                  icon: _tabIndex == 3
                                      ? CupertinoIcons.gear_alt_fill
                                      : CupertinoIcons.gear,
                                  label: s.navSettings,
                                  active: _tabIndex == 3,
                                  onTap: () => _selectTab(3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ComposeGlassOrb(
                        isOpen: _dialOpen,
                        onTap: _toggleDial,
                        onLongPress: _openVoiceAdd,
                      ),
                    ],
                  ),
                ),

                // Radial Fan Arc (Option 2: Real Positioned bounds so hit-testing works 100%)
                AnimatedBuilder(
                  animation: _dialCtrl,
                  builder: (context, _) {
                    if (_dialCtrl.value <= 0.01) {
                      return const SizedBox.shrink();
                    }
                    final dockBottom = math.max(
                      16.0,
                      MediaQuery.of(context).padding.bottom + 6,
                    );
                    final voiceT = CurvedAnimation(
                      parent: _dialCtrl,
                      curve: const Interval(
                        0.0,
                        0.82,
                        curve: Curves.easeOutBack,
                      ),
                      reverseCurve: Curves.easeInCubic,
                    ).value;

                    final manualT = CurvedAnimation(
                      parent: _dialCtrl,
                      curve: const Interval(
                        0.10,
                        1.0,
                        curve: Curves.easeOutBack,
                      ),
                      reverseCurve: Curves.easeInCubic,
                    ).value;

                    return Positioned.fill(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Top Arc Item: Manual Entry
                          Positioned.directional(
                            textDirection: Directionality.of(context),
                            end: 22,
                            bottom: dockBottom + 4 + (134.0 * manualT),
                            child: Opacity(
                              opacity: manualT.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: (0.55 + 0.45 * manualT).clamp(0.2, 1.08),
                                alignment: AlignmentDirectional.centerEnd,
                                child: _RadialFanAction(
                                  label: s.isEnglish
                                      ? 'Manual Entry'
                                      : 'إضافة يدوي',
                                  icon: CupertinoIcons.pencil,
                                  circleColor: GeebyColors.ink(isDark),
                                  iconColor: isDark
                                      ? GeebyColors.darkBg
                                      : GeebyColors.lightCard,
                                  isDark: isDark,
                                  onTap: () {
                                    _closeDial();
                                    _openQuickAdd(initialTab: 1);
                                  },
                                ),
                              ),
                            ),
                          ),
                          // Diagonal Arc Item: Voice Quick Add
                          Positioned.directional(
                            textDirection: Directionality.of(context),
                            end: 22 + (16.0 * voiceT),
                            bottom: dockBottom + 4 + (74.0 * voiceT),
                            child: Opacity(
                              opacity: voiceT.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: (0.55 + 0.45 * voiceT).clamp(0.2, 1.08),
                                alignment: AlignmentDirectional.centerEnd,
                                child: _RadialFanAction(
                                  label: s.isEnglish ? 'Voice' : 'بالصوت',
                                  icon: CupertinoIcons.mic_fill,
                                  circleColor: GeebyColors.terra(isDark),
                                  iconColor: Colors.white,
                                  isDark: isDark,
                                  onTap: () {
                                    _closeDial();
                                    _openVoiceAdd();
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
            ),
        ),
      ),
    );
  }
}

