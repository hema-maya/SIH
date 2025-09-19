// lib/services/api.dart
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class Api {
  static String get base {
    if (kIsWeb) {
      return "http://127.0.0.1:3000"; // Web
    } else if (Platform.isAndroid) {
      return "http://10.0.2.2:3000"; // Android Emulator
    } else {
      return "http://127.0.0.1:3000"; // Desktop
    }
  }

  /// ---------------- AUTH ----------------
  static Future<Map<String, dynamic>> signup(
    String username,
    String password,
    String role,
  ) async {
    final res = await http.post(
      Uri.parse("$base/signup"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "username": username,
        "password": password,
        "role": role,
      }),
    );
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final res = await http.post(
      Uri.parse("$base/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );
    return jsonDecode(res.body);
  }

  /// ---------------- FARMER ----------------
  static Future<Map<String, dynamic>> uploadImage({
    required Uint8List bytes,
    required String filename,
    required int userId,
    required String username,
    required String role,
  }) async {
    final uri = Uri.parse("$base/verify");
    final request = http.MultipartRequest("POST", uri);
    request.fields['user_id'] = userId.toString();
    request.fields['username'] = username;
    request.fields['role'] = role;
    request.files.add(
      http.MultipartFile.fromBytes("file", bytes, filename: filename),
    );
    final streamed = await request.send();
    final respStr = await streamed.stream.bytesToString();
    return jsonDecode(respStr);
  }

  static Future<List<dynamic>> getUploads() async {
    final res = await http.get(Uri.parse("$base/uploads"));
    return jsonDecode(res.body);
  }

  /// ---------------- COLLECTOR ----------------
  static Future<List<dynamic>> getCollectorRequests() async {
    final res = await http.get(Uri.parse("$base/collector/requests"));
    return jsonDecode(res.body);
  }

  /// ---------------- MANUFACTURER ----------------
  static Future<Map<String, dynamic>> manufacturerUse(int manuId) async {
    final res = await http.get(Uri.parse("$base/manufacturer/$manuId"));
    return jsonDecode(res.body);
  }

  /// ---------------- WAREHOUSE ----------------
  static Future<Map<String, dynamic>> warehouseStore(int warehouseId) async {
    final res = await http.get(Uri.parse("$base/warehouse/$warehouseId"));
    return jsonDecode(res.body);
  }

  /// ---------------- RETAIL ----------------
  static Future<Map<String, dynamic>> retailList(
    int retailId,
    String productName,
  ) async {
    final res = await http.post(
      Uri.parse("$base/retail/$retailId/list"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"product": productName}),
    );
    return jsonDecode(res.body);
  }

  /// ---------------- LAB ----------------
  /// ---------------- LAB ----------------
  static Future<Map<String, dynamic>> labVerify(
    int labId,
    String outcome,
  ) async {
    final res = await http.post(
      Uri.parse("$base/lab/$labId/verify"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"outcome": outcome}),
    );
    return jsonDecode(res.body);
  }

  /// ---------------- CONSUMER ----------------
  static Future<Map<String, dynamic>> consumerBuy(
    int consumerId,
    String productName,
  ) async {
    final res = await http.post(
      Uri.parse("$base/consumer/$consumerId/buy"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"product": productName}),
    );
    return jsonDecode(res.body);
  }

  /// ---------------- UTILS ----------------
  static String downloadImageUrl(int id) => "$base/download/$id";
}
