import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/system_user_model.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/config/app_config.dart';

abstract class UserRemoteDataSource {
  Future<List<SystemUser>> getUsers({int limit = 20, int offset = 0});
  Future<SystemUser> getUser(String userId);
  Future<SystemUser> createUser(CreateUserRequest request);
  Future<SystemUser> updateUser(String userId, UpdateUserRequest request);
  Future<void> deactivateUser(String userId);
  Future<List<SystemUserRole>> getUserRoles(String userId);
  Future<void> assignRole(String userId, String roleId);
  Future<void> removeRole(String userId, String roleId);
  Future<void> changePassword(String userId, String newPassword);
  Future<SystemUser> uploadUserAvatar(
    String userId,
    Uint8List bytes,
    String fileName, {
    String? description,
    bool isPublic = true,
  });
  Future<void> deleteUserAvatar(String userId);
}

class UserRemoteDataSourceImpl implements UserRemoteDataSource {
  final ApiClient apiClient;

  UserRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<SystemUser>> getUsers({int limit = 20, int offset = 0}) async {
    try {
      final response = await apiClient.get(
        '/users',
        queryParameters: {
          'limit': limit,
          'offset': offset,
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] as List<dynamic>? ?? []);

        return data
            .map((json) => SystemUser.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Error al obtener usuarios: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al obtener usuarios: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al obtener usuarios');
    }
  }

  @override
  Future<SystemUser> getUser(String userId) async {
    try {
      final response = await apiClient.get('/users/$userId');

      if (response.statusCode == 200) {
        return SystemUser.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception('Error al obtener usuario: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al obtener usuario: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al obtener usuario');
    }
  }

  @override
  Future<SystemUser> createUser(CreateUserRequest request) async {
    try {
      // Usar el endpoint de registro que requiere tenant_id
      final response = await apiClient.post(
        '/auth/register',
        data: request.toJson(), // Ya incluye tenant_id
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // El endpoint de registro devuelve un UserResponse, necesitamos convertirlo
        final userData = response.data as Map<String, dynamic>;
        return SystemUser.fromJson(userData);
      } else {
        throw Exception('Error al crear usuario: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al crear usuario: ${e.message}');
        debugPrint('❌ [USERS] Response: ${e.response?.data}');
      }

      String errorMessage = 'Error al crear usuario';
      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data.containsKey('error')) {
          errorMessage = data['error'].toString();
        }
      }

      throw Exception(errorMessage);
    }
  }

  @override
  Future<SystemUser> updateUser(
      String userId, UpdateUserRequest request) async {
    try {
      final response = await apiClient.put(
        '/users/$userId',
        data: request.toJson(),
      );

      if (response.statusCode == 200) {
        return SystemUser.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception('Error al actualizar usuario: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al actualizar usuario: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al actualizar usuario');
    }
  }

  @override
  Future<void> deactivateUser(String userId) async {
    try {
      final response = await apiClient.delete('/users/$userId');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Error al desactivar usuario: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al desactivar usuario: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al desactivar usuario');
    }
  }

  @override
  Future<List<SystemUserRole>> getUserRoles(String userId) async {
    try {
      final response = await apiClient.get('/users/$userId/roles');

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] as List<dynamic>? ?? []);

        return data
            .map(
                (json) => SystemUserRole.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Error al obtener roles: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al obtener roles: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al obtener roles');
    }
  }

  @override
  Future<void> assignRole(String userId, String roleId) async {
    try {
      final response = await apiClient.post(
        '/users/$userId/roles',
        data: {'role_id': roleId},
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error al asignar rol: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al asignar rol: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al asignar rol');
    }
  }

  @override
  Future<void> removeRole(String userId, String roleId) async {
    try {
      final response = await apiClient.delete('/users/$userId/roles/$roleId');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Error al remover rol: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al remover rol: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al remover rol');
    }
  }

  @override
  Future<void> changePassword(String userId, String newPassword) async {
    try {
      final response = await apiClient.put(
        AppConfig.userPasswordEndpoint(userId),
        data: {'password': newPassword},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception(
            'Error al actualizar contraseña: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al actualizar contraseña: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al actualizar contraseña');
    }
  }

  @override
  Future<SystemUser> uploadUserAvatar(
    String userId,
    Uint8List bytes,
    String fileName, {
    String? description,
    bool isPublic = true,
  }) async {
    try {
      final formData = FormData.fromMap({
        'profile_image': MultipartFile.fromBytes(bytes, filename: fileName),
        'is_public': isPublic.toString(),
        if (description != null) 'description': description,
      });

      final response = await apiClient.post(
        AppConfig.userProfileImageEndpoint(userId),
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : <String, dynamic>{};
        final userJson = data['data'] ?? data['user'] ?? data;
        return SystemUser.fromJson(userJson as Map<String, dynamic>);
      }
      throw Exception('Error al subir avatar: ${response.statusCode}');
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al subir avatar: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al subir avatar');
    }
  }

  @override
  Future<void> deleteUserAvatar(String userId) async {
    try {
      final response = await apiClient.delete(
        AppConfig.userProfileImageEndpoint(userId),
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Error al eliminar avatar: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [USERS] Error al eliminar avatar: ${e.message}');
      }
      throw Exception(e.message ?? 'Error al eliminar avatar');
    }
  }
}
