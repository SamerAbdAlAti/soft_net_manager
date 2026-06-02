import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FontScaleCubit extends Cubit<double> {
  static const _key = 'font_scale';
  final SharedPreferences _prefs;

  FontScaleCubit(this._prefs)
      : super((_prefs.getDouble(_key) ?? 1.0).clamp(1.0, 3.0));

  void setScale(double scale) {
    final clamped = scale.clamp(1.0, 3.0);
    _prefs.setDouble(_key, clamped);
    emit(clamped);
  }
}
