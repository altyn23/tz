import 'package:intl/intl.dart';

final _timeFormatter = DateFormat('HH:mm');
final _dateFormatter = DateFormat('dd.MM.yyyy');

String formatTimeRange(DateTime start, DateTime end) {
  final localStart = start.toLocal();
  final localEnd = end.toLocal();
  return '${_timeFormatter.format(localStart)}-${_timeFormatter.format(localEnd)}';
}

String formatDate(DateTime date) => _dateFormatter.format(date.toLocal());

String formatMoney(int value) =>
    NumberFormat.decimalPattern('ru').format(value);
