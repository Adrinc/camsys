import '../../../../core/config/app_config.dart';

/// Modelo de usuario para gestión del sistema
class SystemUser {
  final String id;
  final String tenantId;
  final String? tenantName;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final bool emailVerified;
  final String? lastLoginAt;
  final String createdAt;
  final List<SystemUserRole>? roles;

  SystemUser({
    required this.id,
    required this.tenantId,
    this.tenantName,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
    this.emailVerified = false,
    this.lastLoginAt,
    required this.createdAt,
    this.roles,
  });

  factory SystemUser.fromJson(Map<String, dynamic> json) {
    List<SystemUserRole>? rolesList;
    if (json['roles'] != null) {
      rolesList = (json['roles'] as List<dynamic>)
          .map((r) => SystemUserRole.fromJson(r as Map<String, dynamic>))
          .toList();
    }

    return SystemUser(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String,
      tenantName: json['tenant_name'] as String?,
      email: json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      phone: json['phone'] as String?,
      avatarUrl: AppConfig.getProxiedImageUrl(json['avatar_url'] as String?),
      isActive: json['is_active'] as bool? ?? true,
      emailVerified: json['email_verified'] as bool? ?? false,
      lastLoginAt: json['last_login_at'] as String?,
      createdAt: json['created_at'] as String,
      roles: rolesList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      if (tenantName != null) 'tenant_name': tenantName,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'avatar_url': avatarUrl,
      'is_active': isActive,
      'email_verified': emailVerified,
      'last_login_at': lastLoginAt,
      'created_at': createdAt,
      if (roles != null) 'roles': roles!.map((r) => r.toJson()).toList(),
    };
  }

  String get fullName => '$firstName $lastName'.trim();

  SystemUser copyWith({
    String? id,
    String? tenantId,
    String? tenantName,
    String? email,
    String? firstName,
    String? lastName,
    String? phone,
    String? avatarUrl,
    bool? isActive,
    bool? emailVerified,
    String? lastLoginAt,
    String? createdAt,
    List<SystemUserRole>? roles,
  }) {
    return SystemUser(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      tenantName: tenantName ?? this.tenantName,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isActive: isActive ?? this.isActive,
      emailVerified: emailVerified ?? this.emailVerified,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt ?? this.createdAt,
      roles: roles ?? this.roles,
    );
  }
}

/// Modelo de rol de usuario
class SystemUserRole {
  final String id;
  final String name;
  final String? description;

  SystemUserRole({
    required this.id,
    required this.name,
    this.description,
  });

  factory SystemUserRole.fromJson(Map<String, dynamic> json) {
    return SystemUserRole(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (description != null) 'description': description,
    };
  }
}

/// Request para crear usuario
class CreateUserRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String? phone;
  final String tenantId; // Tenant al que pertenece el usuario

  CreateUserRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    this.phone,
    required this.tenantId,
  });

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'password': password,
      'first_name': firstName,
      'last_name': lastName,
      'tenant_id': tenantId,
      if (phone != null) 'phone': phone,
    };
  }
}

/// Request para actualizar usuario
class UpdateUserRequest {
  final String firstName;
  final String lastName;
  final String? phone;

  UpdateUserRequest({
    required this.firstName,
    required this.lastName,
    this.phone,
  });

  Map<String, dynamic> toJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      if (phone != null) 'phone': phone,
    };
  }
}

/// Estadísticas de usuarios
class UserStats {
  final int total;
  final int active;
  final int inactive;
  final int verified;

  UserStats({
    required this.total,
    required this.active,
    required this.inactive,
    required this.verified,
  });
}
