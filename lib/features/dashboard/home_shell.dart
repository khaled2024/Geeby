import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/l10n/geeby_strings.dart';
import '../../core/parser/parsed_transaction.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../insights/insights_tab.dart';
import '../settings/settings_tab.dart';
import '../transactions/cubit/geeby_cubit.dart';
import '../transactions/cubit/geeby_state.dart';
import '../transactions/quick_add_sheet.dart';
import '../transactions/transactions_tab.dart';
import 'dashboard_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  int _previousTabIndex = 0;
  String? _toastMessage;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<GeebyCubit>()
        ..refreshPlatformStatus()
        ..drainNativeQueue()
        ..checkClipboardForTransaction();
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

  void _selectTab(int index) {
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

                // Floating Glass Pill Dock (4 tabs) + Separate Glowing + Orb at the end
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: math.max(16.0, MediaQuery.of(context).padding.bottom + 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: LiquidGlassCard(
                          borderRadius: 32,
                          blur: 34,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 5,
                          ),
                          tintColor: isDark
                              ? const Color(0xFF151927).withValues(alpha: 0.88)
                              : Colors.white.withValues(alpha: 0.94),
                          borderColor: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.black.withValues(alpha: 0.07),
                          shadowOpacity: isDark ? 0.34 : 0.10,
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
                        onTap: () => _openQuickAdd(initialTab: 1),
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

class _ComposeGlassOrb extends StatefulWidget {
  const _ComposeGlassOrb({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_ComposeGlassOrb> createState() => _ComposeGlassOrbState();
}

class _ComposeGlassOrbState extends State<_ComposeGlassOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                GeebyColors.mintGlow,
                GeebyColors.emeraldPrimary,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: GeebyColors.emeraldPrimary.withValues(alpha: 0.42),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            CupertinoIcons.plus,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor =
        isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final inactiveColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.50);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: active ? 14 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color:
              active ? activeColor.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: active
              ? Border.all(
                  color: activeColor.withValues(alpha: 0.26),
                  width: 0.6,
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: active ? 1.08 : 0.96,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              child: Icon(
                icon,
                size: 21,
                color: active ? activeColor : inactiveColor,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: active
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: activeColor,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmartClipboardBanner extends StatelessWidget {
  const _SmartClipboardBanner({
    required this.suggestion,
    required this.onAccept,
    required this.onDismiss,
  });

  final ParsedTransaction suggestion;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = GeebyStrings.of(context);
    final dirLabel = switch (suggestion.direction) {
      TransactionDirection.expense => s.isEnglish ? 'Expense' : 'صرف',
      TransactionDirection.income => s.isEnglish ? 'Income' : 'إيداع',
      TransactionDirection.selfTransfer =>
        s.isEnglish ? 'Self Transfer' : 'تحويل داخلي',
    };

    return LiquidGlassCard(
      borderRadius: 24,
      blur: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: GeebyColors.mintGlow.withValues(alpha: 0.38),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: GeebyColors.mintGlow.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              CupertinoIcons.doc_on_clipboard_fill,
              size: 19,
              color: isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.clipboardDetected(dirLabel),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatMoney(suggestion.amount, currency: suggestion.currency, isEnglish: s.isEnglish)} • ${suggestion.sourceName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
            color: isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary,
            borderRadius: BorderRadius.circular(12),
            onPressed: onAccept,
            child: Text(
              s.add,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isDark ? GeebyColors.emeraldDeep : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 4),
          LiquidGlassCircleButton(
            icon: CupertinoIcons.xmark,
            size: 28,
            iconSize: 13,
            onTap: onDismiss,
          ),
        ],
      ),
    );
  }
}
