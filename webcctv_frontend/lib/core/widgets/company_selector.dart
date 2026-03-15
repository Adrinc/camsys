import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../providers/tenant_provider.dart';
import '../theme/theme_provider.dart';
import '../models/company.dart';

/// Widget para seleccionar la compañía actual (multi-tenant)
class CompanySelector extends StatelessWidget {
  const CompanySelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TenantProvider>(
      builder: (context, tenantProvider, child) {
        if (tenantProvider.availableCompanies.isEmpty) {
          return const SizedBox.shrink();
        }

        if (tenantProvider.availableCompanies.length == 1) {
          // Solo una compañía, mostrar solo el nombre
          final company = tenantProvider.currentCompany;
          return Row(
            children: [
              Icon(
                Icons.business,
                size: 18,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Text(
                company?.name ?? '',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          );
        }

        // Múltiples compañías, mostrar dropdown
        return PopupMenuButton<Company>(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.business,
                  size: 18,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  tenantProvider.currentCompany?.name ?? 'Seleccionar compañía',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
          onSelected: (company) async {
            final success = await tenantProvider.switchCompany(company.id);
            if (success && context.mounted) {
              // Aplicar branding del tenant al tema
              final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
              try {
                final tenantColor = company.primaryColorValue;
                themeProvider.setPrimaryColor(tenantColor);
                if (kDebugMode) {
                  debugPrint('🎨 [TENANT] Aplicando color del tenant: ${company.primaryColor}');
                }
              } catch (e) {
                if (kDebugMode) {
                  debugPrint('⚠️ [TENANT] Error al aplicar color: $e');
                }
              }
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Compañía cambiada a: ${company.name}'),
                  duration: const Duration(seconds: 2),
                ),
              );
              // Recargar menú con la nueva compañía
              // Esto se puede hacer automáticamente si el MenuProvider escucha cambios
            } else if (!success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tenantProvider.error ?? 'Error al cambiar compañía'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          },
          itemBuilder: (context) {
            return tenantProvider.availableCompanies.map((company) {
              final isSelected = company.id == tenantProvider.currentCompanyId;
              return PopupMenuItem<Company>(
                value: company,
                child: Row(
                  children: [
                    if (isSelected)
                      Icon(
                        Icons.check,
                        size: 18,
                        color: Theme.of(context).primaryColor,
                      )
                    else
                      const SizedBox(width: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            company.name,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected
                                  ? Theme.of(context).primaryColor
                                  : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          if (company.rfc != null)
                            Text(
                              company.rfc!,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList();
          },
        );
      },
    );
  }
}
