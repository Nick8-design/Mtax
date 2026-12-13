import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'model/paye_return.dart';

class LocalCacheService {
  static const String _returnsPrefix = 'cache_returns_';
  static const String _detailPrefix = 'cache_return_';

  Future<void> saveReturns(String userId, List<PayeReturn> returns) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(returns.map((r) => r.toJson()).toList());
    await prefs.setString('$_returnsPrefix$userId', encoded);
  }

  Future<List<PayeReturn>?> getCachedReturns(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_returnsPrefix$userId');
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((item) => PayeReturn.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveReturnDetail(String userId, PayeReturn item) async {
    final idKey = item.id ?? item.localId ?? '';
    if (idKey.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(item.toJson());
    await prefs.setString('$_detailPrefix${userId}_$idKey', encoded);
  }

  Future<PayeReturn?> getCachedReturnDetail(String userId, String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_detailPrefix${userId}_$id');
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PayeReturn.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCache(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    for (final k in keys) {
      if (k.startsWith('$_returnsPrefix$userId') ||
          k.startsWith('$_detailPrefix$userId')) {
        await prefs.remove(k);
      }
    }
  }
}
