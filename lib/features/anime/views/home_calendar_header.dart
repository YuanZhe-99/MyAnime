import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

/// The calendar grid still builds its default header buttons with SDK Material.
/// Its title slot lets the app provide all three controls from `material_ui`.
const homeCalendarHeaderStyle = HeaderStyle(
  leftChevronVisible: false,
  rightChevronVisible: false,
  formatButtonVisible: false,
);

/// Purpose: Render an accessible header for the calendar's focused page.
/// Inputs: Localized title, lazy calendar controller, formats and selection callback.
/// Returns: A row of Material controls.
/// Side effects: Changing the page or format invokes the existing calendar hooks.
/// Notes: TableCalendar creates and disposes the controller after building the header.
Widget homeCalendarHeader(
  BuildContext context, {
  required String title,
  required PageController? Function() controller,
  required Map<CalendarFormat, String> formats,
  required CalendarFormat selected,
  required ValueChanged<CalendarFormat> onChanged,
}) {
  final labels = MaterialLocalizations.of(context);
  final order = formats.keys.toList(growable: false);
  const duration = Duration(milliseconds: 300);
  return Row(
    children: [
      IconButton(
        tooltip: labels.previousPageTooltip,
        onPressed: () => controller()?.previousPage(
          duration: duration,
          curve: Curves.easeOut,
        ),
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      if (order.length > 1)
        Flexible(
          child: OutlinedButton(
            onPressed: () =>
                onChanged(order[(order.indexOf(selected) + 1) % order.length]),
            child: Text(formats[selected]!, overflow: TextOverflow.ellipsis),
          ),
        ),
      IconButton(
        tooltip: labels.nextPageTooltip,
        onPressed: () =>
            controller()?.nextPage(duration: duration, curve: Curves.easeOut),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}
