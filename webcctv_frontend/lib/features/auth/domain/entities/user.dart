import '../../../../core/models/company.dart';

class User {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? avatarUrl;
  final String? preferredLanguage;
  final String? role;
  final String? companyId; // Compañía actual (current_company_id)
  final List<Company>? companies; // Lista de compañías a las que pertenece

  User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.avatarUrl,
    this.preferredLanguage,
    this.role,
    this.companyId,
    this.companies,
  });

  String get fullName => '$firstName $lastName';

  /// Obtiene la compañía actual
  Company? get currentCompany {
    if (companyId == null || companies == null || companies!.isEmpty) {
      return null;
    }
    try {
      return companies!.firstWhere(
        (c) => c.id == companyId,
      );
    } catch (e) {
      // Si no encuentra, retornar la primera disponible
      return companies!.first;
    }
  }

  /// Verifica si el usuario tiene acceso a una compañía
  bool hasAccessToCompany(String companyId) {
    if (companies == null || companies!.isEmpty) {
      return false;
    }
    return companies!.any((c) => c.id == companyId && c.isActive);
  }
}
