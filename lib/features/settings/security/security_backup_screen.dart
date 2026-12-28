import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/core/l10n/geeby_strings.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/core/widgets/ios_selection_widgets.dart';
import 'package:geeby/core/widgets/liquid_glass_widgets.dart';
import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';

class SecurityBackupScreen extends StatelessWidget {
  const SecurityBackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? GeebyColors.mintGlow : GeebyColors.emeraldPrimary;
    final s = GeebyStrings.of(context);
    final en = s.isEnglish;

    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocBuilder<GeebyCubit, GeebyState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        LiquidGlassCircleButton(
                          icon: s.backChevron,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            en ? 'Security & Backup' : 'الأمان والنسخ الاحتياطي',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        GeebyGroupedSection(
                          header: en ? 'App Protection' : 'حماية التطبيق',
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    CupertinoIcons.lock_shield_fill,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          en
                                              ? 'FaceID / Biometric Lock'
                                              : 'قفل بـ FaceID / البصمة',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Text(
                                          en
                                              ? 'Protect your transactions when opening the app'
                                              : 'حماية معاملاتك عند فتح التطبيق',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  CupertinoSwitch(
                                    value: state.biometricLockEnabled,
                                    activeTrackColor: accent,
                                    onChanged: (v) {
                                      HapticFeedback.selectionClick();
                                      context
                                          .read<GeebyCubit>()
                                          .toggleBiometricLock(v);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            _ActionRow(
                              icon: CupertinoIcons.bell_fill,
                              title: en
                                  ? 'Send Test Notification'
                                  : 'تجربة إشعار تنبيه محلي',
                              subtitle: en
                                  ? 'Verify bill reminders & 80% budget alerts'
                                  : 'تأكيد عمل تذكيرات الأقساط وتنبيه 80% للميزانية',
                              color: GeebyColors.sandGold,
                              onTap: () => context
                                  .read<GeebyCubit>()
                                  .sendTestNotification(),
                            ),
                          ],
                        ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.04),
                        const SizedBox(height: 20),
                        GeebyGroupedSection(
                          header: en
                              ? 'Export & Backup'
                              : 'تصدير التقارير والنسخ الاحتياطي',
                          children: [
                            _ActionRow(
                              icon: CupertinoIcons.table,
                              title: en
                                  ? 'Export Transactions (CSV / Excel)'
                                  : 'تصدير تقرير المعاملات (CSV / Excel)',
                              subtitle: en
                                  ? 'Ready to open in Excel or Numbers'
                                  : 'ملف جاهز للفتح في Excel أو Numbers',
                              color: GeebyColors.incomeDark,
                              onTap: () => context
                                  .read<GeebyCubit>()
                                  .exportTransactionsCsv(),
                            ),
                            _ActionRow(
                              icon: CupertinoIcons.cloud_upload_fill,
                              title: en
                                  ? 'Full Local Backup (JSON)'
                                  : 'نسخة احتياطية كاملة (JSON)',
                              subtitle: en
                                  ? 'Save to iCloud Drive or Google Drive'
                                  : 'احفظها على iCloud Drive أو Google Drive',
                              color: accent,
                              onTap: () => context
                                  .read<GeebyCubit>()
                                  .exportJsonBackup(),
                            ),
                          ],
                        )
                            .animate()
                            .fadeIn(delay: 90.ms, duration: 320.ms)
                            .slideY(begin: 0.04),
                        const SizedBox(height: 20),
                        GeebyGroupedSection(
                          header: en ? 'Data Management' : 'إدارة البيانات',
                          children: [
                            _ActionRow(
                              icon: CupertinoIcons.trash_fill,
                              title: en
                                  ? 'Reset All Data & Accounts'
                                  : 'تصفير جميع البيانات والحسابات',
                              subtitle: en
                                  ? 'Delete all transactions and start fresh'
                                  : 'حذف كل المعاملات والحسابات والبدء من الصفر',
                              color: GeebyColors.expenseDark,
                              onTap: () => _confirmReset(context),
                            ),
                          ],
                        )
                            .animate()
                            .fadeIn(delay: 150.ms, duration: 320.ms)
                            .slideY(begin: 0.04),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    final en = GeebyStrings.of(context).isEnglish;
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogCtx) => CupertinoAlertDialog(
        title: Text(en ? 'Reset all data?' : 'تصفير كل البيانات؟'),
        content: Text(
          en
              ? 'All transactions, accounts, and commitments will be deleted permanently.'
              : 'سيتم حذف جميع المعاملات والحسابات والأقساط والبدء بتطبيق فارغ تماماً.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(en ? 'Cancel' : 'إلغاء'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await context.read<GeebyCubit>().resetAllData();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(en ? 'Reset Now' : 'تصفير الآن'),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(GeebyStrings.of(context).forwardChevron, size: 15),
          ],
        ),
      ),
    );
  }
}

/// Calm full-screen FaceID / Biometric Lock Gate when biometric lock is active.
class BiometricLockGate extends StatelessWidget {
  const BiometricLockGate({super.key});

  @override
  Widget build(BuildContext context) {
    final en = GeebyStrings.of(context).isEnglish;
    return LiquidGlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Image.asset(
                    'assets/icon/geeby_icon.png',
                    width: 88,
                    height: 88,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  en ? 'Geeby is Locked' : 'جيبي مقفول لحمايتك',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  en
                      ? 'Use FaceID or Biometrics to unlock'
                      : 'استخدم FaceID أو البصمة لفتح التطبيق',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 28),
                GeebyPrimaryButton(
                  label: en ? 'Unlock with FaceID' : 'فتح بـ FaceID / البصمة',
                  icon: CupertinoIcons.lock_open_fill,
                  onPressed: () =>
                      context.read<GeebyCubit>().unlockWithBiometrics(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
