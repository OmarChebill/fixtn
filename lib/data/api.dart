import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? token;

  static const _configured = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_configured.isNotEmpty) return _configured;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return android ? 'http://10.0.2.2:3000' : 'http://localhost:3000';
  }

  Map<String, String> get authHeaders =>
      {if (token != null) 'Authorization': 'Bearer $token'};

  Future<dynamic> send(String method, String path,
      {Object? json, Uint8List? bytes}) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers.addAll(authHeaders);
    if (json != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(json);
    } else if (bytes != null) {
      request.headers['Content-Type'] = 'application/octet-stream';
      request.bodyBytes = bytes;
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(Duration(seconds: bytes == null ? 12 : 60));
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on Exception {
      throw const ApiException(
          'Serveur injoignable. Vérifiez votre connexion et que le serveur est démarré.');
    }

    dynamic data;
    try {
      final body = utf8.decode(response.bodyBytes);
      data = body.isEmpty ? null : jsonDecode(body);
    } on FormatException {
      throw ApiException('Réponse inattendue du serveur.', response.statusCode);
    }
    if (response.statusCode >= 400) {
      final message = data is Map ? data['error'] : null;
      throw ApiException(
          message is String ? message : 'Erreur du serveur.', response.statusCode);
    }
    return data;
  }

  void close() => _client.close();
}
