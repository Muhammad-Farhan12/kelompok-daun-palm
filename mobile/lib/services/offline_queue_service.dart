import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sesi_panen.dart';

class OfflineQueueService {
  static const _key = 'offline_queue';

  static Future<List<SesiPanen>> getQueue() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key) ?? '[]';
    return (json.decode(raw) as List).map((e) => SesiPanen.fromJson(e)).toList();
  }

  static Future<void> add(SesiPanen session) async {
    final queue = await getQueue();
    queue.add(session);
    await _save(queue);
  }

  static Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  static Future<void> _save(List<SesiPanen> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, json.encode(queue.map((e) => e.toJson()).toList()));
  }
}
