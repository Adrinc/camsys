import '../../domain/entities/user.dart';
import '../../../../core/models/company.dart';
import '../../../../core/config/app_config.dart';

class UserModel extends User {
  UserModel({
    required super.id,
    required super.email,
    required super.firstName,
    required super.lastName,
    super.phone,
    super.avatarUrl,
    super.preferredLanguage,
    super.role,
    super.companyId,
    super.companies,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Parsear lista de compañías
    List<Company>? companiesList;
    if (json['companies'] != null) {
      companiesList = (json['companies'] as List<dynamic>)
          .map((c) => Company.fromJson(c as Map<String, dynamic>))
          .toList();
    }

    return UserModel(
      id: json['id'] ?? json['user_id'] ?? '',
      email: json['email'] ?? '',
      firstName: json['first_name'] ?? json['firstName'] ?? '',
      lastName: json['last_name'] ?? json['lastName'] ?? '',
      phone: json['phone'],
      avatarUrl: AppConfig.getProxiedImageUrl(
        json['avatar_url'] ?? json['avatarUrl'],
      ),
      preferredLanguage:
          json['preferred_language'] ?? json['preferredLanguage'],
      role: json['role'],
      // El backend devuelve tenant_id en el UserResponse del login
      companyId: json['current_company_id'] ??
          json['company_id'] ??
          json['companyId'] ??
          json['tenant_id'],
      companies: companiesList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'avatar_url': avatarUrl,
      'preferred_language': preferredLanguage,
      'role': role,
      'current_company_id': companyId,
      'company_id': companyId,
      'companies': companies?.map((c) => c.toJson()).toList(),
    };
  }
}
