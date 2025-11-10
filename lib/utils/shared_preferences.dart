import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences appPreferences;
Future<SharedPreferences> setupSharedPreferences() async {
  final prefs = await SharedPreferences.getInstance();
  appPreferences = prefs;
  return prefs;
}
