import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/io/geeby_spreadsheet_service.dart';
import '../../core/l10n/geeby_strings.dart';
import '../../core/theme/geeby_theme.dart';
import '../../core/widgets/calm_animated_widgets.dart';
import '../../core/widgets/ios_selection_widgets.dart';
import '../../core/widgets/liquid_glass_widgets.dart';
import '../transactions/cubit/geeby_cubit.dart';

class ImportExportSheet extends StatefulWidget {
  const ImportExportSheet({super.key, this.initialTab = 0});

  final int initialTab; // 0 = Export, 1 = Import

  @override
  State<ImportExportSheet> createState() => _ImportExportSheetState();
}

class _ImportExportSheetState extends State<ImportExportSheet> {
  late int _tab;
  ParsedSpreadsheetTable? _table;
  ImportColumnMapping _mapping = const ImportColumnMapping();
  List<ImportPreviewRow> _previewRows = const [];
  bool _showPreview = false;
  bool _skipDuplicates = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  Future<void> _pickFile() async {
    HapticFeedback.selectionClick();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final file = result.files.first;
      var bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Empty file');
      }

      final table = GeebySpreadsheetService.parseSpreadsheetBytes(
        bytes: bytes,
        fileName: file.name,
      );
      if (table.headers.isEmpty || table.rows.isEmpty) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = GeebyStrings.of(context).isEnglish
                ? 'The selected file has no data rows.'
                : 'الملف المختار لا يحتوي على صفوف بيانات.';
          });
        }
        return;
      }

      final detected = GeebySpreadsheetService.autoDetectMapping(table.headers);
      if (mounted) {
        setState(() {
          _table = table;
          _mapping = detected;
          _showPreview = false;
          _previewRows = const [];
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = GeebyStrings.of(context).isEnglish
              ? 'Could not read the file. Make sure it is a valid CSV or Excel (.xlsx).'
              : 'تعذر قراءة الملف. تأكد إنه ملف CSV أو Excel (.xlsx) سليم.';
        });
      }
    }
  }

  void _buildPreview() {
    if (_table == null || !_mapping.isValid) {
      setState(() {
        _error = GeebyStrings.of(context).isEnglish
            ? 'Please map at least the Amount column.'
            : 'يرجى تحديد عمود "المبلغ" على الأقل.';
      });
      return;
    }
    HapticFeedback.selectionClick();
    final existing = context.read<GeebyCubit>().state.transactions;
    final preview = GeebySpreadsheetService.buildImportPreview(
      table: _table!,
      mapping: _mapping,
      existingTransactions: existing,
    );
    setState(() {
      _previewRows = preview;
      _showPreview = true;
      _error = null;
    });
  }

  Future<void> _confirmImport() async {
    setState(() => _busy = true);
    await context.read<GeebyCubit>().importSpreadsheetRows(
          _previewRows,
          skipDuplicates: _skipDuplicates,
        );
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;

    return LiquidGlassSheetContainer(
      title: en ? 'Excel & CSV Data' : 'استيراد وتصدير Excel / CSV',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GeebySlidingSegment<int>(
            values: {
              0: en ? 'Export' : 'تصدير',
              1: en ? 'Import' : 'استيراد',
            },
            selected: _tab,
            onChanged: (v) => setState(() {
              _tab = v;
              _error = null;
            }),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: GeebyColors.terraTint(isDark),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: GeebyColors.terra(isDark),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_tab == 0)
            _buildExportTab(context, isDark, en)
          else
            _buildImportTab(context, isDark, en),
        ],
      ),
    );
  }

  Widget _buildExportTab(BuildContext context, bool isDark, bool en) {
    final txCount = context.watch<GeebyCubit>().state.transactions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: GeebyColors.bg(isDark),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: GeebyColors.border(isDark)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                en ? 'INCLUDED IN EXPORT' : 'محتوى التقرير',
                style: GeebyTypography.sectionLabel(isDark, isEnglish: en),
              ),
              const SizedBox(height: 8),
              Text(
                en
                    ? '• Sheet 1 (Transactions): $txCount entries with date, amount, currency, direction, account, category, merchant, status, and raw note.\n• Sheet 2 (Summary): Current cycle budget, safe-to-spend daily allowance, and category breakdown.'
                    : '• الشيت الأول (المعاملات): $txCount معاملة بالتاريخ والمبلغ والعملة والاتجاه والحساب والفئة والتاجر والملاحظة.\n• الشيت الثاني (ملخص الدورة): الميزانية والمتاح لليوم وتوزيع الفئات ونسبها.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: GeebyColors.muted(isDark),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GeebyPrimaryButton(
          label: en
              ? 'Export Excel Workbook (.xlsx)'
              : 'تصدير ملف Excel بشيتين (.xlsx)',
          icon: CupertinoIcons.table_fill,
          onPressed: () async {
            await context.read<GeebyCubit>().exportExcelWorkbook();
            if (context.mounted) Navigator.pop(context);
          },
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () async {
            HapticFeedback.lightImpact();
            await context.read<GeebyCubit>().exportTransactionsCsv();
            if (context.mounted) Navigator.pop(context);
          },
          child: Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              color: GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: GeebyColors.border(isDark)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.doc_text_fill,
                  size: 17,
                  color: GeebyColors.terra(isDark),
                ),
                const SizedBox(width: 8),
                Text(
                  en
                      ? 'Export 2 CSV Files (Transactions + Summary)'
                      : 'تصدير ملفين CSV (المعاملات + الملخص)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: GeebyColors.ink(isDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImportTab(BuildContext context, bool isDark, bool en) {
    if (_busy) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 34),
        child: Center(child: CupertinoActivityIndicator(radius: 13)),
      );
    }

    if (_table == null) {
      return Column(
        children: [
          GestureDetector(
            onTap: _pickFile,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              decoration: BoxDecoration(
                color: GeebyColors.terraTint(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: GeebyColors.terra(isDark).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    CupertinoIcons.cloud_upload_fill,
                    size: 32,
                    color: GeebyColors.terra(isDark),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    en
                        ? 'Choose CSV or Excel (.xlsx) File'
                        : 'اختر ملف CSV أو Excel (.xlsx)',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: GeebyColors.terra(isDark),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    en
                        ? 'You will map columns and preview duplicates before saving.'
                        : 'هتراجع ربط الأعمدة ومعاينة التكرار قبل الحفظ.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: GeebyColors.muted(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (!_showPreview) {
      final headers = _table!.headers;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_table!.fileName} (${_table!.rows.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GeebyTypography.mono(
                    size: 12,
                    color: GeebyColors.terra(isDark),
                  ),
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 28),
                onPressed: _pickFile,
                child: Text(
                  en ? 'Change file' : 'تغيير الملف',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.muted(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            en ? 'COLUMN MAPPING' : 'ربط الأعمدة',
            style: GeebyTypography.sectionLabel(isDark, isEnglish: en),
          ),
          const SizedBox(height: 8),
          _ColumnMapperRow(
            label: en ? 'Amount *' : 'المبلغ *',
            headers: headers,
            selectedIdx: _mapping.amountCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(amountCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Date' : 'التاريخ',
            headers: headers,
            selectedIdx: _mapping.dateCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(dateCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Direction (Expense/Income)' : 'النوع (صرف / دخل)',
            headers: headers,
            selectedIdx: _mapping.directionCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(directionCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Merchant / Title' : 'التاجر / الوصف',
            headers: headers,
            selectedIdx: _mapping.merchantCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(merchantCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Category' : 'الفئة',
            headers: headers,
            selectedIdx: _mapping.categoryCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(categoryCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Account / Source' : 'الحساب / المصدر',
            headers: headers,
            selectedIdx: _mapping.accountCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(accountCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Currency' : 'العملة',
            headers: headers,
            selectedIdx: _mapping.currencyCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(currencyCol: v)),
          ),
          _ColumnMapperRow(
            label: en ? 'Raw Note' : 'ملاحظة',
            headers: headers,
            selectedIdx: _mapping.noteCol,
            onChanged: (v) =>
                setState(() => _mapping = _mapping.copyWith(noteCol: v)),
          ),
          const SizedBox(height: 14),
          GeebyPrimaryButton(
            label: en ? 'Preview & Check Duplicates' : 'معاينة وفحص التكرار',
            onPressed: _buildPreview,
          ),
        ],
      );
    }

    // Step 3: Preview & Duplicate Summary
    final newRows = _previewRows.where((r) => r.isValid && !r.isDuplicate).length;
    final dupRows = _previewRows.where((r) => r.isValid && r.isDuplicate).length;
    final invalidRows = _previewRows.where((r) => !r.isValid).length;
    final toImportCount = _skipDuplicates ? newRows : (newRows + dupRows);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _PreviewStatBadge(
              label: en ? 'New' : 'جديد',
              count: newRows,
              bg: GeebyColors.sageTint(isDark),
              fg: GeebyColors.sage(isDark),
            ),
            const SizedBox(width: 8),
            _PreviewStatBadge(
              label: en ? 'Duplicate' : 'مكرر',
              count: dupRows,
              bg: GeebyColors.amberTint(isDark),
              fg: GeebyColors.amber(isDark),
            ),
            if (invalidRows > 0) ...[
              const SizedBox(width: 8),
              _PreviewStatBadge(
                label: en ? 'Invalid' : 'غير صالح',
                count: invalidRows,
                bg: GeebyColors.terraTint(isDark),
                fg: GeebyColors.terra(isDark),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (dupRows > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: GeebyColors.border(isDark)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    en
                        ? 'Skip duplicate rows automatically'
                        : 'تخطي المعاملات المكررة تلقائياً',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: GeebyColors.ink(isDark),
                    ),
                  ),
                ),
                CupertinoSwitch(
                  value: _skipDuplicates,
                  activeTrackColor: GeebyColors.sage(isDark),
                  onChanged: (v) => setState(() => _skipDuplicates = v),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: Container(
            decoration: BoxDecoration(
              color: GeebyColors.bg(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: GeebyColors.border(isDark)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _previewRows.take(30).length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: GeebyColors.border(isDark)),
              itemBuilder: (context, idx) {
                final r = _previewRows[idx];
                final badgeColor = !r.isValid
                    ? GeebyColors.terra(isDark)
                    : r.isDuplicate
                        ? GeebyColors.amber(isDark)
                        : GeebyColors.sage(isDark);
                final badgeText = !r.isValid
                    ? (en ? 'Invalid' : 'خطأ')
                    : r.isDuplicate
                        ? (en ? 'Duplicate' : 'مكرر')
                        : (en ? 'New' : 'جديد');

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.merchant ?? r.sourceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: GeebyColors.ink(isDark),
                              ),
                            ),
                            Text(
                              '${dateFmt.format(r.timestamp)} • ${r.direction.name}',
                              style: TextStyle(
                                fontSize: 11,
                                color: GeebyColors.muted(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatMoney(
                          r.amount,
                          currency: r.currency,
                          isEnglish: en,
                        ),
                        style: GeebyTypography.mono(
                          size: 12,
                          color: GeebyColors.ink(isDark),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _showPreview = false),
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: GeebyColors.bg(isDark),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: GeebyColors.border(isDark)),
                  ),
                  child: Text(
                    en ? 'Edit Mapping' : 'تعديل الأعمدة',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: GeebyColors.ink(isDark),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: GeebyPrimaryButton(
                label: en
                    ? 'Import $toImportCount Entries'
                    : 'استيراد $toImportCount معاملة',
                onPressed: toImportCount > 0 ? _confirmImport : () {},
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ColumnMapperRow extends StatelessWidget {
  const _ColumnMapperRow({
    required this.label,
    required this.headers,
    required this.selectedIdx,
    required this.onChanged,
  });

  final String label;
  final List<String> headers;
  final int selectedIdx;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final en = GeebyStrings.of(context).isEnglish;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: GeebyColors.ink(isDark),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: GeebyColors.bg(isDark),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: GeebyColors.border(isDark)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: (selectedIdx >= -1 && selectedIdx < headers.length)
                      ? selectedIdx
                      : -1,
                  dropdownColor: GeebyColors.card(isDark),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: GeebyColors.ink(isDark),
                  ),
                  items: [
                    DropdownMenuItem<int>(
                      value: -1,
                      child: Text(
                        en ? 'Not mapped' : 'غير محدد',
                        style: TextStyle(color: GeebyColors.muted(isDark)),
                      ),
                    ),
                    for (var i = 0; i < headers.length; i++)
                      DropdownMenuItem<int>(
                        value: i,
                        child: Text(
                          headers[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) onChanged(v);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewStatBadge extends StatelessWidget {
  const _PreviewStatBadge({
    required this.label,
    required this.count,
    required this.bg,
    required this.fg,
  });

  final String label;
  final int count;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: GeebyTypography.mono(
                size: 16,
                weight: FontWeight.w700,
                color: fg,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
