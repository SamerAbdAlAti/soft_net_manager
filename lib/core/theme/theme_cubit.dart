import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  final SharedPreferences _prefs;
  static const _key = 'theme_dark_mode';

  ThemeCubit(this._prefs)
      : super(_prefs.getBool(_key) == true ? ThemeMode.dark : ThemeMode.light);

  bool get isDark => state == ThemeMode.dark;

  void toggle() {
    final goingDark = state == ThemeMode.light;
    _prefs.setBool(_key, goingDark);
    emit(goingDark ? ThemeMode.dark : ThemeMode.light);
  }
}
