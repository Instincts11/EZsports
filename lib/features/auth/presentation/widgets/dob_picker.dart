import 'package:ezsports/core/constants/app_colors.dart';
import 'package:flutter/material.dart';

// Player theme: navy sheet, teal accent, cream text.
const Color _sheet = AppColors.playerBackground;
const Color _tile = AppColors.playerCardAlt;
const Color _accent = AppColors.playerAccent;
const Color _text = AppColors.playerCream;
const Color _muted = AppColors.playerMuted;
const Color _faded = Color(0xFF3E5262);

const List<String> _weekdays = <String>['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
const List<String> _monthNames = <String>[
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const List<String> _dayNames = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Slides the date-of-birth calendar up from the bottom. Returns the chosen day, or null on Cancel.
Future<DateTime?> showDobPicker(BuildContext context, {DateTime? initial}) {
  final DateTime today = DateUtils.dateOnly(DateTime.now());
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: _sheet,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (BuildContext context) => _DobSheet(
      initial: initial ?? DateTime(today.year - 12, today.month, today.day),
      first: DateTime(today.year - 60),
      last: today,
    ),
  );
}

class _DobSheet extends StatefulWidget {
  const _DobSheet({required this.initial, required this.first, required this.last});

  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_DobSheet> createState() => _DobSheetState();
}

class _DobSheetState extends State<_DobSheet> {
  late DateTime _selected = widget.initial;
  late DateTime _month = DateTime(widget.initial.year, widget.initial.month);
  bool _choosingYear = false;

  bool get _canGoBack => _month.isAfter(DateTime(widget.first.year, widget.first.month));
  bool get _canGoForward => _month.isBefore(DateTime(widget.last.year, widget.last.month));

  void _shiftMonth(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  void _pickDay(DateTime day) {
    setState(() {
      _selected = day;
      if (day.month != _month.month) {
        _month = DateTime(day.year, day.month);
      }
    });
  }

  void _pickYear(int year) {
    setState(() {
      final int month = year == widget.last.year && _month.month > widget.last.month ? widget.last.month : _month.month;
      _month = DateTime(year, month);
      _choosingYear = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 14),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: _faded, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          // The calendar scrolls on short phones; the buttons below stay pinned to the bottom.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'DATE OF BIRTH',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _accent),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_dayNames[_selected.weekday - 1]}, ${_selected.day} ${_monthNames[_selected.month - 1].substring(0, 3)} ${_selected.year}',
                        style: const TextStyle(fontFamily: 'serif', fontSize: 24, fontWeight: FontWeight.w600, color: _text),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 0),
                  child: _header(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    alignment: Alignment.topCenter,
                    child: _choosingYear ? _yearGrid() : _dayGrid(),
                  ),
                ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: _tile))),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _SheetButton(
                    label: 'Cancel',
                    fill: _tile,
                    text: _text,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SheetButton(
                    label: 'Continue',
                    fill: _accent,
                    text: _sheet,
                    onTap: () => Navigator.of(context).pop(_selected),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _choosingYear = !_choosingYear),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text),
                ),
                Icon(_choosingYear ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded, color: _accent),
              ],
            ),
          ),
        ),
        const Spacer(),
        if (!_choosingYear) ...<Widget>[
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous month',
            onTap: _canGoBack ? () => _shiftMonth(-1) : null,
          ),
          const SizedBox(width: 8),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next month',
            onTap: _canGoForward ? () => _shiftMonth(1) : null,
          ),
        ],
      ],
    );
  }

  Widget _dayGrid() {
    final int lead = DateTime(_month.year, _month.month).weekday % 7; // Sunday first
    return Column(
      key: const ValueKey<String>('days'),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: _weekdays
                .map((String label) => Expanded(
                      child: Center(
                        child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _muted)),
                      ),
                    ))
                .toList(),
          ),
        ),
        // Always six rows, so the sheet keeps its height from month to month.
        for (int row = 0; row < 6; row++)
          Row(
            children: List<Widget>.generate(7, (int column) {
              final DateTime day = DateTime(_month.year, _month.month, 1 - lead + row * 7 + column);
              return Expanded(child: _dayCell(day));
            }),
          ),
      ],
    );
  }

  Widget _dayCell(DateTime day) {
    final bool inMonth = day.month == _month.month;
    final bool allowed = !day.isAfter(widget.last) && !day.isBefore(widget.first);
    final bool selected = DateUtils.isSameDay(day, _selected);
    final Color color = selected ? _sheet : (inMonth && allowed ? _text : _faded);

    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: selected ? _accent : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: allowed ? () => _pickDay(day) : null,
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(fontSize: 16, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _yearGrid() {
    final List<int> years = <int>[for (int year = widget.last.year; year >= widget.first.year; year--) year];
    return SizedBox(
      key: const ValueKey<String>('years'),
      height: 306,
      child: GridView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.8,
        ),
        itemCount: years.length,
        itemBuilder: (BuildContext context, int index) {
          final int year = years[index];
          final bool current = year == _month.year;
          return Material(
            color: current ? _accent : _tile,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pickYear(year),
              child: Center(
                child: Text(
                  '$year',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: current ? _sheet : _text),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _tile,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, color: onTap == null ? _faded : _text),
          ),
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, required this.fill, required this.text, required this.onTap});

  final String label;
  final Color fill;
  final Color text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Center(
            child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: text)),
          ),
        ),
      ),
    );
  }
}
