import 'dart:typed_data';
import '../data/datasources/user_remote_datasource.dart';
import '../data/models/system_user_model.dart';

/// Servicio para gestión de usuarios
class UserService {
  final UserRemoteDataSource _dataSource;

  UserService({required UserRemoteDataSource dataSource})
      : _dataSource = dataSource;

  /// Obtiene todos los usuarios con paginación
  Future<List<SystemUser>> getAllUsers(
      {int limit = 100, int offset = 0}) async {
    return await _dataSource.getUsers(limit: limit, offset: offset);
  }

  /// Obtiene un usuario por ID
  Future<SystemUser> getUser(String userId) async {
    return await _dataSource.getUser(userId);
  }

  /// Crea un nuevo usuario
  Future<SystemUser> createUser(CreateUserRequest request) async {
    return await _dataSource.createUser(request);
  }

  /// Actualiza un usuario existente
  Future<SystemUser> updateUser(
      String userId, UpdateUserRequest request) async {
    return await _dataSource.updateUser(userId, request);
  }

  /// Desactiva un usuario
  Future<void> deactivateUser(String userId) async {
    return await _dataSource.deactivateUser(userId);
  }

  /// Obtiene los roles de un usuario
  Future<List<SystemUserRole>> getUserRoles(String userId) async {
    return await _dataSource.getUserRoles(userId);
  }

  /// Asigna un rol a un usuario
  Future<void> assignRole(String userId, String roleId) async {
    return await _dataSource.assignRole(userId, roleId);
  }

  /// Remueve un rol de un usuario
  Future<void> removeRole(String userId, String roleId) async {
    return await _dataSource.removeRole(userId, roleId);
  }

  /// Actualiza la contraseña de un usuario
  Future<void> changePassword(String userId, String newPassword) async {
    return await _dataSource.changePassword(userId, newPassword);
  }

  /// Sube avatar y devuelve usuario actualizado
  Future<SystemUser> uploadUserAvatar(
    String userId,
    Uint8List bytes,
    String fileName, {
    String? description,
    bool isPublic = true,
  }) async {
    return _dataSource.uploadUserAvatar(
      userId,
      bytes,
      fileName,
      description: description,
      isPublic: isPublic,
    );
  }

  /// Elimina avatar del usuario
  Future<void> deleteUserAvatar(String userId) async {
    return _dataSource.deleteUserAvatar(userId);
  }

  /// Calcula estadísticas de usuarios
  Future<UserStats> getUserStats() async {
    final users = await getAllUsers(limit: 1000);

    return UserStats(
      total: users.length,
      active: users.where((u) => u.isActive).length,
      inactive: users.where((u) => !u.isActive).length,
      verified: users.where((u) => u.emailVerified).length,
    );
  }
}
