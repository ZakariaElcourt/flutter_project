import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

String dateRangeLabel(BuildContext context, DateTimeRange range) {
  final dates = MaterialLocalizations.of(context);
  return context.l10n.dateRangeLabel(
    dates.formatShortDate(range.start),
    dates.formatShortDate(range.end),
  );
}

class DateRangeFilter extends StatelessWidget {
  const DateRangeFilter({
    super.key,
    required this.range,
    required this.onChanged,
  });

  final DateTimeRange? range;
  final ValueChanged<DateTimeRange?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = range;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected != null)
          IconButton(
            tooltip: context.l10n.dateRangeClear,
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.clear),
          ),
        IconButton(
          tooltip: selected == null
              ? context.l10n.dateRangeChoose
              : dateRangeLabel(context, selected),
          onPressed: () async {
            final today = DateTime.now();
            final result = await showDateRangePicker(
              context: context,
              initialDateRange: selected,
              firstDate: DateTime(1900),
              lastDate: DateTime(today.year + 5, 12, 31),
              helpText: context.l10n.dateRangeChoose,
            );
            if (context.mounted && result != null) onChanged(result);
          },
          icon: const Icon(Icons.date_range_outlined),
        ),
      ],
    );
  }
}
