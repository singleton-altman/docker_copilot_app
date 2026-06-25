import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_ohos/shared_preferences_ohos.dart';

SharedPreferences? _appPreferences;

Future<SharedPreferences> setupSharedPreferences() async {
  if (defaultTargetPlatform == TargetPlatform.ohos) {
    SharedPreferencesOhos.registerWith();
  }
  _appPreferences ??= await SharedPreferences.getInstance();
  return _appPreferences!;
}

Future<SharedPreferences> ensureAppPreferences() async {
  if (_appPreferences != null) {
    return _appPreferences!;
  }
  return setupSharedPreferences();
}

SharedPreferences get appPreferences {
  final prefs = _appPreferences;
  if (prefs == null) {
    throw StateError('appPreferences 未初始化');
  }
  return prefs;
}
