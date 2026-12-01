import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final storage = FlutterSecureStorage();

Future<void> saveToken(String token) =>
    storage.write(key: 'auth_token', value: token);
Future<String?> getToken() => storage.read(key: 'auth_token');
Future<void> deleteToken() => storage.delete(key: 'auth_token');
