import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  Future<void> setQuizCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasTakenQuiz', true);
  }

  Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', value);
  }

  Future<void> setSkippedLogin(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSkippedLogin', value);
  }

  Future<void> saveDailyReport(String date, String report) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('report_$date', report);
  }

  Future<Map<String, String>> getAllReports() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith('report_'));
    final reports = <String, String>{};
    
    for (final key in keys) {
      final date = key.replaceFirst('report_', '');
      final report = prefs.getString(key) ?? '';
      reports[date] = report;
    }
    
    return reports;
  }

  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}