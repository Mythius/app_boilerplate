import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const _jsonUrl = 'https://test.msouthwick.com/json';
  static const _fileUrl = 'https://test.msouthwick.com/file-upload';

  static Future<bool> postJson(Map<String, dynamic> payload) async {
    try {
      final res = await http.post(
        Uri.parse(_jsonUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> postFile(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final req = http.MultipartRequest('POST', Uri.parse(_fileUrl))
        ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));
      final res = await req.send();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('postFile error: $e');
      return false;
    }
  }

  /// Shows a brief snackbar indicating success or failure.
  static void showResult(BuildContext context, bool ok, String label) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Posted "$label" ✓' : 'Failed to post "$label"'),
        backgroundColor: ok ? Colors.green.shade700 : Colors.red.shade700,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
