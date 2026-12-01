import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class CloudinaryImageUploader {
  CloudinaryImageUploader._({http.Client? client})
    : _client = client ?? http.Client();

  static final instance = CloudinaryImageUploader._();

  static const endpoint =
      'https://api.cloudinary.com/v1_1/gaivelgb/image/upload';
  static const uploadPreset = 'ml_default';

  final http.Client _client;

  Future<String> uploadFile(String path) async {
    if (!await File(path).exists()) {
      throw FileSystemException('File foto tidak ditemukan.', path);
    }
    final request = http.MultipartRequest('POST', Uri.parse(endpoint))
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', path));
    return _send(request);
  }

  Future<String> uploadBytes(Uint8List bytes, String filename) {
    final request = http.MultipartRequest('POST', Uri.parse(endpoint))
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );
    return _send(request);
  }

  Future<String> _send(http.MultipartRequest request) async {
    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = (payload['error'] as Map<String, dynamic>?)?['message'];
      throw HttpException(
        'Cloudinary menolak foto (${response.statusCode}): ${message ?? 'upload gagal'}',
      );
    }
    final secureUrl = payload['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw const FormatException('Cloudinary tidak mengembalikan secure_url.');
    }
    return secureUrl;
  }
}
