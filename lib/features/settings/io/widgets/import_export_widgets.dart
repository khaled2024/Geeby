part of '../import_export_sheet.dart';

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
