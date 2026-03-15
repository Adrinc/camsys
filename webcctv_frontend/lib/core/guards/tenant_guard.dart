import 'package:go_router/go_router.dart';
import '../providers/tenant_provider.dart';

/// Guard para validar que el usuario tenga una compañía seleccionada
class TenantGuard {
  /// Verifica si el usuario tiene una compañía activa
  static bool canActivate(GoRouterState state) {
    // Este guard se ejecutará en el router
    // Necesita acceso al TenantProvider
    return true; // Por ahora siempre permite, se validará en el router
  }

  /// Valida acceso a una compañía específica
  static bool hasAccessToCompany(String companyId, TenantProvider tenantProvider) {
    return tenantProvider.hasAccessToCompany(companyId);
  }
}
