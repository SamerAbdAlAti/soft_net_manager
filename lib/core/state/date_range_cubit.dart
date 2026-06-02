import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/date_format_utils.dart';

class DateRangeState {
  final DateTime from;
  final DateTime to;

  const DateRangeState({required this.from, required this.to});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateRangeState && from == other.from && to == other.to;

  @override
  int get hashCode => from.hashCode ^ to.hashCode;
}

class DateRangeCubit extends Cubit<DateRangeState> {
  final SharedPreferences _prefs;

  static const _fromKey = 'global_date_from';
  static const _toKey = 'global_date_to';

  DateRangeCubit(this._prefs) : super(_loadInitial(_prefs));

  static DateRangeState _loadInitial(SharedPreferences prefs) {
    final fromMs = prefs.getInt(_fromKey);
    final toMs = prefs.getInt(_toKey);
    if (fromMs != null && toMs != null) {
      return DateRangeState(
        from: DateTime.fromMillisecondsSinceEpoch(fromMs),
        to: DateTime.fromMillisecondsSinceEpoch(toMs),
      );
    }
    return DateRangeState(
      from: DateFormatUtils.startOfCurrentMonth,
      to: DateFormatUtils.today,
    );
  }

  void setRange(DateTime from, DateTime to) {
    _prefs.setInt(_fromKey, from.millisecondsSinceEpoch);
    _prefs.setInt(_toKey, to.millisecondsSinceEpoch);
    emit(DateRangeState(from: from, to: to));
  }

  void setThisMonth() {
    final now = DateTime.now();
    setRange(DateTime(now.year, now.month, 1), DateFormatUtils.today);
  }

  void setThisYear() {
    final now = DateTime.now();
    setRange(DateTime(now.year, 1, 1), DateFormatUtils.today);
  }

  void setLast3Months() {
    final now = DateTime.now();
    // DateTime handles month underflow (e.g. month -1 = previous November)
    setRange(DateTime(now.year, now.month - 2, 1), DateFormatUtils.today);
  }
}
