import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';

/// Modelo simplificado de Tenant para el selector
class TenantOption {
  final String id;
  final String name;
  final String? slug;
  final String? logoUrl;
  final bool isActive;

  TenantOption({
    required this.id,
    required this.name,
    this.slug,
    this.logoUrl,
    this.isActive = true,
  });

  factory TenantOption.fromJson(Map<String, dynamic> json) {
    return TenantOption(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      slug: json['slug'],
      logoUrl: json['logo_url'],
      isActive: json['is_active'] ?? true,
    );
  }
}

/// Widget selector de tenant para super_admins
class TenantSelector extends StatefulWidget {
  final String? selectedTenantId;
  final ValueChanged<String?> onTenantChanged;
  final bool showAllOption;

  const TenantSelector({
    super.key,
    this.selectedTenantId,
    required this.onTenantChanged,
    this.showAllOption = false,
  });

  @override
  State<TenantSelector> createState() => _TenantSelectorState();
}

class _TenantSelectorState extends State<TenantSelector> {
  final ApiClient _apiClient = ApiClient.instance;
  List<TenantOption> _tenants = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTenants();
  }

  Future<void> _loadTenants() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await _apiClient.get('/tenants', queryParameters: {
        'limit': 100,
        'offset': 0,
      });

      final List<dynamic> data = response.data['tenants'] ?? response.data;
      _tenants = data
          .map((json) => TenantOption.fromJson(json))
          .where((t) => t.isActive)
          .toList();

      // Ordenar por nombre
      _tenants.sort((a, b) => a.name.compareTo(b.name));

      if (kDebugMode) {
        debugPrint('🏢 [TenantSelector] Loaded ${_tenants.length} tenants');
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [TenantSelector] Error loading tenants: $e');
      }
      setState(() {
        _error = 'Error cargando tenants';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Cargando...'),
          ],
        ),
      );
    }

    if (_error != null || _tenants.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border:
              Border.all(color: theme.colorScheme.error.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 16, color: theme.colorScheme.error),
            const SizedBox(width: 8),
            Text(_error ?? 'Sin tenants',
                style: TextStyle(color: theme.colorScheme.error)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        border:
            Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: widget.selectedTenantId,
          hint: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.business, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                widget.showAllOption
                    ? 'Todos los tenants'
                    : 'Seleccionar tenant',
                style: TextStyle(color: theme.colorScheme.onSurface),
              ),
            ],
          ),
          icon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
          isDense: true,
          items: [
            if (widget.showAllOption)
              DropdownMenuItem<String?>(
                value: null,
                child: Row(
                  children: [
                    Icon(Icons.dashboard,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    const Text('Todos los tenants'),
                  ],
                ),
              ),
            ..._tenants.map((tenant) => DropdownMenuItem<String?>(
                  value: tenant.id,
                  child: Row(
                    children: [
                      if (tenant.logoUrl != null && tenant.logoUrl!.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            tenant.logoUrl!,
                            width: 20,
                            height: 20,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.business,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        )
                      else
                        Icon(Icons.business,
                            size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          tenant.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),
          ],
          onChanged: widget.onTenantChanged,
        ),
      ),
    );
  }
}
