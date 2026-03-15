# Guía Multi-Tenant - Frontend Flutter

## 📋 Introducción

El frontend de SymTickets CCTV está diseñado para soportar múltiples compañías (tenants) de forma nativa. Cada usuario puede pertenecer a múltiples compañías y cambiar entre ellas dinámicamente.

## 🏗️ Arquitectura Multi-Tenant

### Componentes Principales

1. **TenantProvider**: Gestiona la compañía actual y las compañías disponibles
2. **Company Model**: Representa una compañía con sus datos
3. **User Model**: Incluye `companyId` (actual) y `companies` (lista)
4. **ApiClient**: Incluye automáticamente `X-Company-ID` en todas las peticiones
5. **MenuProvider**: Filtra el menú por compañía actual
6. **CompanySelector**: Widget para cambiar de compañía

## 🔑 Flujo de Autenticación Multi-Tenant

### 1. Login

```dart
// El backend devuelve:
{
  "token": "...",
  "user": {
    "id": "uuid",
    "email": "user@example.com",
    "current_company_id": "company-uuid-1",
    "companies": [
      {
        "company_id": "company-uuid-1",
        "name": "Compañía A",
        "role": "admin",
        "permissions": ["tickets.create", "tickets.view"]
      },
      {
        "company_id": "company-uuid-2",
        "name": "Compañía B",
        "role": "viewer",
        "permissions": ["tickets.view"]
      }
    ]
  }
}
```

### 2. Inicialización del TenantProvider

```dart
// Después del login exitoso:
final tenantProvider = Provider.of<TenantProvider>(context, listen: false);
tenantProvider.setAvailableCompanies(user.companies ?? []);
// La compañía actual se establece automáticamente desde user.companyId
```

### 3. Peticiones HTTP con Company ID

Todas las peticiones HTTP incluyen automáticamente el header `X-Company-ID`:

```dart
// ApiClient agrega automáticamente:
headers: {
  'Authorization': 'Bearer $token',
  'X-Company-ID': currentCompanyId, // ← Agregado automáticamente
}
```

## 📦 Componentes

### TenantProvider

Gestiona el estado de la compañía actual:

```dart
final tenantProvider = Provider.of<TenantProvider>(context);

// Obtener compañía actual
final currentCompany = tenantProvider.currentCompany;
final companyId = tenantProvider.currentCompanyId;

// Cambiar de compañía
await tenantProvider.switchCompany(newCompanyId);

// Verificar acceso
bool hasAccess = tenantProvider.hasAccessToCompany(companyId);
```

### CompanySelector Widget

Widget para seleccionar la compañía actual:

```dart
CompanySelector() // Se muestra en el header del layout
```

## 🔒 Seguridad

### Validación de Acceso

1. **En el Frontend**: `TenantProvider.hasAccessToCompany()` valida que el usuario tenga acceso
2. **En el Backend**: El middleware valida el `X-Company-ID` contra el JWT
3. **En las Queries**: Todas las queries SQL incluyen `WHERE company_id = $1`

### Headers HTTP

Todas las peticiones incluyen:

```
Authorization: Bearer <jwt_token>
X-Company-ID: <current_company_id>
```

## 🎯 Mejores Prácticas

### 1. Siempre Usar TenantProvider

```dart
// ✅ CORRECTO
final companyId = Provider.of<TenantProvider>(context).currentCompanyId;

// ❌ INCORRECTO
final companyId = user.companyId; // Puede estar desactualizado
```

### 2. Validar Acceso Antes de Operaciones

```dart
final tenantProvider = Provider.of<TenantProvider>(context);
if (!tenantProvider.hasAccessToCompany(companyId)) {
  // Mostrar error o redirigir
  return;
}
```

### 3. Recargar Datos al Cambiar Compañía

```dart
tenantProvider.addListener(() {
  // Recargar menú, datos, etc.
  menuProvider.refreshMenu();
  // Recargar otros datos específicos de la compañía
});
```

### 4. Persistencia de Company ID

El `companyId` actual se guarda en `SharedPreferences` para persistir entre sesiones.

## 🔄 Flujo de Cambio de Compañía

```text
1. Usuario hace clic en CompanySelector
   ↓
2. Se muestra lista de compañías disponibles
   ↓
3. Usuario selecciona nueva compañía
   ↓
4. TenantProvider.switchCompany(companyId)
   ↓
5. Se guarda en SharedPreferences
   ↓
6. Se notifica a todos los listeners
   ↓
7. MenuProvider recarga menú con nueva compañía
   ↓
8. Todas las peticiones HTTP incluyen nuevo X-Company-ID
```

## 📝 Ejemplo de Uso

### En un Widget

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<TenantProvider>(
      builder: (context, tenantProvider, child) {
        final company = tenantProvider.currentCompany;
        
        return Column(
          children: [
            Text('Compañía actual: ${company?.name}'),
            // Mostrar datos filtrados por compañía
          ],
        );
      },
    );
  }
}
```

### En un Service

```dart
class MyService {
  final ApiClient _apiClient = ApiClient.instance;
  final TenantProvider _tenantProvider;
  
  Future<List<Data>> getData() async {
    // El ApiClient ya incluye X-Company-ID automáticamente
    final response = await _apiClient.get('/data');
    // El backend filtra automáticamente por company_id
    return parseData(response.data);
  }
}
```

## ⚠️ Consideraciones Importantes

1. **JWT debe incluir companies**: El token debe contener la lista de compañías del usuario
2. **Validación en backend**: El backend debe validar que el `X-Company-ID` corresponde al usuario
3. **Aislamiento de datos**: Todas las queries deben incluir `company_id`
4. **Menú dinámico**: El menú se filtra por compañía actual
5. **Configuraciones**: Las configuraciones pueden ser globales o por compañía

## 🚀 Próximos Pasos

- [ ] Implementar cambio de compañía en el backend
- [ ] Agregar validación de permisos por compañía
- [ ] Implementar caché de datos por compañía
- [ ] Agregar indicadores visuales de compañía actual
- [ ] Implementar notificaciones al cambiar compañía
