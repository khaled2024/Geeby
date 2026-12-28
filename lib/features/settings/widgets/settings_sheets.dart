part of '../settings_tab.dart';

extension _SettingsTabSheets on SettingsTab {
  void _openFontSheet(BuildContext context, GeebyFont current) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          buildWhen: (p, c) => p.fontFamily != c.fontFamily,
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en ? 'App Font' : 'اختيار خط التطبيق',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: GeebyFont.values.map((font) {
                  final selected = state.fontFamily == font;
                  final accent = Theme.of(ctx).colorScheme.primary;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctx.read<GeebyCubit>().setFontFamily(font);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.withValues(alpha: 0.14)
                              : Theme.of(ctx)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? accent : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                font.label,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                size: 20,
                                color: accent,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Sheet 2: My Accounts Manager (Add, Edit & Delete) ──
  void _openAccountsSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final bankCtrl = TextEditingController(text: 'InstaPay');
    final idCtrl = TextEditingController();
    int? editingId;

    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => BlocBuilder<GeebyCubit, GeebyState>(
            builder: (ctx, state) {
              final en = GeebyStrings.of(ctx).isEnglish;
              return LiquidGlassSheetContainer(
                title: en
                    ? 'My Accounts (Self-Transfers)'
                    : 'حساباتي (لفصل التحويلات الداخلية)',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.userAccounts.isNotEmpty) ...[
                      ...state.userAccounts.map(
                        (acc) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: editingId == acc.id
                                  ? Theme.of(ctx)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.12)
                                  : Theme.of(ctx)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        acc.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${acc.bankName} • ${acc.identifier}',
                                        style:
                                            Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(30, 30),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setModalState(() {
                                      editingId = acc.id;
                                      nameCtrl.text = acc.name;
                                      bankCtrl.text = acc.bankName;
                                      idCtrl.text = acc.identifier;
                                    });
                                  },
                                  child: Icon(
                                    CupertinoIcons.pencil,
                                    size: 17,
                                    color: Theme.of(ctx).colorScheme.primary,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(30, 30),
                                  onPressed: () {
                                    if (editingId == acc.id) {
                                      setModalState(() {
                                        editingId = null;
                                        nameCtrl.clear();
                                        idCtrl.clear();
                                      });
                                    }
                                    ctx
                                        .read<GeebyCubit>()
                                        .deleteUserAccount(acc.id);
                                  },
                                  child: const Icon(
                                    CupertinoIcons.trash,
                                    size: 17,
                                    color: GeebyColors.expenseDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: en
                            ? 'Account Name (e.g. Banque Misr)'
                            : 'اسم الحساب (مثلاً: بنك مصر)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: bankCtrl,
                            decoration: InputDecoration(
                              labelText:
                                  en ? 'Bank / Wallet' : 'البنك / المحفظة',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: idCtrl,
                            decoration: InputDecoration(
                              labelText: en
                                  ? 'InstaPay / Last 4 digits'
                                  : 'عنوان InstaPay / آخر 4 أرقام',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GeebyPrimaryButton(
                      label: editingId != null
                          ? (en ? 'Save Account Changes' : 'حفظ تعديل الحساب')
                          : (en ? 'Add Account' : 'إضافة الحساب'),
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty ||
                            idCtrl.text.trim().isEmpty) {
                          return;
                        }
                        if (editingId != null) {
                          ctx.read<GeebyCubit>().updateUserAccount(
                                id: editingId!,
                                name: nameCtrl.text.trim(),
                                bankName: bankCtrl.text.trim(),
                                identifier: idCtrl.text.trim(),
                              );
                          setModalState(() => editingId = null);
                        } else {
                          ctx.read<GeebyCubit>().addUserAccount(
                                name: nameCtrl.text.trim(),
                                bankName: bankCtrl.text.trim(),
                                identifier: idCtrl.text.trim(),
                              );
                        }
                        nameCtrl.clear();
                        idCtrl.clear();
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Sheet 3: Billing Cycle & Monthly Budget ──
  void _openBudgetCycleSheet(BuildContext context) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en ? 'Budget & Billing Cycle' : 'دورة الشهر والميزانية',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GeebyCupertinoSliderRow(
                    label: en ? 'Salary Day' : 'بداية الشهر (يوم المرتب)',
                    valueLabel: en
                        ? 'Day ${state.billingCycleStartDay}'
                        : 'يوم ${state.billingCycleStartDay}',
                    value: state.billingCycleStartDay.toDouble(),
                    min: 1,
                    max: 28,
                    divisions: 27,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setBillingCycleDay(v.round()),
                  ),
                  GeebyCupertinoSliderRow(
                    label: en ? 'Monthly Budget' : 'الميزانية الشهرية',
                    valueLabel: formatMoney(
                      state.monthlyBudget,
                      isEnglish: en,
                    ),
                    value: state.monthlyBudget.clamp(3000, 60000),
                    min: 3000,
                    max: 60000,
                    divisions: 57,
                    onChanged: (v) =>
                        ctx.read<GeebyCubit>().setMonthlyBudget(v),
                  ),
                  const SizedBox(height: 12),
                  GeebyPrimaryButton(
                    label: en ? 'Done' : 'تم',
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Sheet 4: Multi-Currency FX Rates Editor ──
  void _openFxRatesSheet(BuildContext context) {
    final currencies = ['USD', 'EUR', 'SAR', 'AED', 'GBP'];
    showGeebyGlassSheet<void>(
      context: context,
      builder: (sheetCtx) => BlocProvider.value(
        value: context.read<GeebyCubit>(),
        child: BlocBuilder<GeebyCubit, GeebyState>(
          builder: (ctx, state) {
            final en = GeebyStrings.of(ctx).isEnglish;
            return LiquidGlassSheetContainer(
              title: en
                  ? 'Foreign Currency Rates (FX)'
                  : 'أسعار تحويل العملات للجنيه (FX)',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    en
                        ? 'Used to convert foreign-currency transactions (like Netflix or Apple) into EGP automatically.'
                        : 'تُستخدم لتحويل أي معاملة بعملة أجنبية (زي Netflix أو Apple) تلقائياً للجنيه المصري في إجمالي الشهر.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  ...currencies.map((code) {
                    final rate = state.fxRates[code] ?? 1.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(ctx)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '1 $code',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '= ${rate.toStringAsFixed(2)} ج.م',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(ctx).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 28),
                              color: Theme.of(ctx)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              onPressed: () =>
                                  _editSingleFxRate(ctx, code, rate),
                              child: Text(
                                'تعديل',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(ctx).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _editSingleFxRate(BuildContext context, String code, double current) {
    final ctrl = TextEditingController(text: current.toStringAsFixed(2));
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogCtx) => CupertinoAlertDialog(
        title: Text('سعر صرف $code بالجنيه'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            placeholder: 'مثلاً: 50.00',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('إلغاء'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final val = double.tryParse(
                    ArabicNormalizer.normalize(ctrl.text)
                        .replaceAll(',', '')
                        .trim(),
                  ) ??
                  0;
              if (val > 0) {
                context.read<GeebyCubit>().updateFxRate(code, val);
              }
              Navigator.pop(dialogCtx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  // ── Sheet 5: iPhone Shortcuts Animated Video Guide ──
  void _openIosShortcutsSheet(BuildContext context, Color accent) {
    showGeebyGlassSheet<void>(
      context: context,
      builder: (_) => const ShortcutsVideoGuideSheet(),
    );
  }

}
