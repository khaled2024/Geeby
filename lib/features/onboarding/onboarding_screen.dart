import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/features/settings/guides/android_video_guide.dart';
import 'package:geeby/features/settings/guides/shortcuts_video_guide.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';

part 'widgets/onboarding_steps.dart';
part 'widgets/onboarding_components.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  final _ipaCtrl = TextEditingController();
  int _step = 0;
  int _selectedCycleDay = 1;
  double _selectedBudget = 15000;

  static const _totalSteps = 4;

  void _refresh(VoidCallback fn) => setState(fn);

  @override
  void dispose() {
    _pageController.dispose();
    _ipaCtrl.dispose();
    super.dispose();
  }

  Future<void> _goTo(int nextStep) async {
    HapticFeedback.selectionClick();
    setState(() => _step = nextStep);
    await _pageController.animateToPage(
      nextStep,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    HapticFeedback.lightImpact();
    final cubit = context.read<GeebyCubit>();
    await cubit.setBillingCycleDay(_selectedCycleDay);
    await cubit.setMonthlyBudget(_selectedBudget);

    final ipa = _ipaCtrl.text.trim();
    if (ipa.isNotEmpty) {
      await cubit.addUserAccount(
        name: 'حسابي الأساسي',
        bankName: ipa.contains('@') ? 'InstaPay' : 'بنك',
        identifier: ipa,
      );
    }

    await cubit.completeOnboarding();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final terra = GeebyColors.terra(isDark);
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // ── Cairo Paper Top Bar: Back/Dots on start, Skip on end ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      LiquidGlassCircleButton(
                        icon: s.backChevron,
                        size: 36,
                        iconSize: 15,
                        onTap: () => _goTo(_step - 1),
                      ),
                      const SizedBox(width: 12),
                    ],
                    // Minimal Cairo Paper progress pill + dots
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_totalSteps, (i) {
                        final isCurrent = i == _step;
                        final isDone = i < _step;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          height: 5,
                          width: isCurrent ? 26 : 6,
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: isCurrent
                                ? terra
                                : isDone
                                    ? terra.withValues(alpha: 0.45)
                                    : GeebyColors.border(isDark),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    if (_step < _totalSteps - 1)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: const Size(36, 32),
                        onPressed: _finish,
                        child: Text(
                          en ? 'Skip' : 'تخطي',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: GeebyColors.muted(isDark),
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 32),
                  ],
                ),
              ),

              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildWelcomeStep(context, isDark, en),
                    _buildBudgetStep(context, isDark, en),
                    _buildAccountStep(context, isDark, en),
                    _buildSyncStep(context, isDark, en),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: GeebyPrimaryButton(
                  label: _step < _totalSteps - 1
                      ? (en ? 'Continue' : 'متابعة')
                      : (en ? 'Start Using Geeby' : 'ابدأ استخدام جَيْبي'),
                  icon: _step == _totalSteps - 1
                      ? CupertinoIcons.checkmark_alt
                      : null,
                  onPressed: () {
                    if (_step < _totalSteps - 1) {
                      _goTo(_step + 1);
                    } else {
                      _finish();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Cairo Paper Editorial Welcome (1:1 Stitch) ──
}
