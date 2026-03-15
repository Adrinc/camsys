import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../domain/entities/user.dart';
import '../models/user_model.dart';
import '../../../../core/config/app_config.dart';

abstract class AuthLocalDataSource {
  Future<void> saveUser(User user);
  Future<User?> getCurrentUser();
  Future<void> clearUser();
  Future<void> saveAccessToken(String token);
  Future<String?> getAccessToken();
  Future<void> saveRefreshToken(String token);
  Future<String?> getRefreshToken();
  Future<void> clearTokens();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final FlutterSecureStorage secureStorage;
  final SharedPreferences sharedPreferences;

  AuthLocalDataSourceImpl({
    required this.secureStorage,
    required this.sharedPreferences,
  });

  @override
  Future<void> saveUser(User user) async {
    final userJson = (user as UserModel).toJson();
    await sharedPreferences.setString(AppConfig.userKey, jsonEncode(userJson));
  }

  @override
  Future<User?> getCurrentUser() async {
    final userJsonString = sharedPreferences.getString(AppConfig.userKey);
    if (userJsonString == null) return null;
    
    try {
      final userJson = jsonDecode(userJsonString) as Map<String, dynamic>;
      return UserModel.fromJson(userJson);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearUser() async {
    await sharedPreferences.remove(AppConfig.userKey);
  }

  @override
  Future<void> saveAccessToken(String token) async {
    await secureStorage.write(key: AppConfig.tokenKey, value: token);
  }

  @override
  Future<String?> getAccessToken() async {
    return await secureStorage.read(key: AppConfig.tokenKey);
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    await secureStorage.write(key: AppConfig.refreshTokenKey, value: token);
  }

  @override
  Future<String?> getRefreshToken() async {
    return await secureStorage.read(key: AppConfig.refreshTokenKey);
  }

  @override
  Future<void> clearTokens() async {
    await secureStorage.delete(key: AppConfig.tokenKey);
    await secureStorage.delete(key: AppConfig.refreshTokenKey);
  }
}
