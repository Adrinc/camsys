/// Modelo de solicitud de login
/// El tenantId es opcional - si no se proporciona, el backend
/// buscará el usuario por email y usará su tenant principal
class LoginRequestModel {
  final String email;
  final String password;
  final String? tenantId; // Opcional para usuarios multi-tenant

  LoginRequestModel({
    required this.email,
    required this.password,
    this.tenantId, // Ya no es requerido
  });

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'email': email,
      'password': password,
    };
    // Solo incluir tenant_id si está presente (para usuarios multi-empresa)
    if (tenantId != null && tenantId!.isNotEmpty) {
      json['tenant_id'] = tenantId;
    }
    return json;
  }
}
