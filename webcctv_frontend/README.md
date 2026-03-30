# SymTickets CCTV - Frontend Web

Panel administrativo web para el sistema de gestión de pólizas CCTV
desarrollado en Flutter.

## Características

- ✅ Módulo de autenticación completo
- ✅ **Soporte Multi-Tenant** (múltiples compañías)
- ✅ Sistema de menús dinámico (filtrado por compañía)
- ✅ Módulos de configuración del sistema
- ✅ Gestión de usuarios, roles y permisos
- ✅ Configuración de temas
- ✅ Administración de menús
- ✅ Selector de compañía en el header

## Estructura del Proyecto

```text
lib/
├── core/                    # Funcionalidades core
│   ├── auth/               # Estado de autenticación
│   ├── config/             # Configuración de la app
│   ├── constants/          # Constantes
│   ├── guards/             # Guards de rutas
│   ├── locale/             # Internacionalización
│   ├── models/             # Modelos core (MenuModule)
│   ├── network/            # Cliente HTTP
│   ├── providers/          # Providers (MenuProvider)
│   ├── services/           # Servicios core
│   ├── theme/              # Gestión de temas
│   ├── utils/              # Utilidades
│   └── widgets/            # Widgets reutilizables
├── features/               # Módulos de funcionalidades
│   ├── auth/               # Autenticación
│   ├── configuration/      # Configuración del sistema
│   ├── dashboard/          # Dashboard principal
│   └── menu/               # Gestión de menús
├── layout/                 # Layouts principales
├── routes/                 # Configuración de rutas
└── main.dart              # Punto de entrada
```

## Configuración

### Variables de Entorno

Editar `lib/core/config/app_config.dart` para configurar la URL del servidor:

```dart
static const String serverUrl = 'http://localhost:8081';
```

## Instalación

```bash
# Instalar dependencias
flutter pub get

# Ejecutar en modo desarrollo
flutter run -d chrome

# Compilar para producción
flutter build web
```

## Desarrollo

El proyecto sigue la arquitectura Clean Architecture con:

- **Data Layer**: Datasources, Models, Repositories
- **Domain Layer**: Entities, Usecases, Repositories (interfaces)
- **Presentation Layer**: Bloc, Pages, Widgets

## Módulos Principales

### Autenticación

- Login con JWT
- Gestión de tokens
- Refresh token automático
- **Soporte multi-tenant**: Usuario puede pertenecer a múltiples compañías

### Multi-Tenant

- **TenantProvider**: Gestiona la compañía actual
- **CompanySelector**: Widget para cambiar de compañía
- **ApiClient**: Incluye automáticamente `X-Company-ID` en todas las peticiones
- **Aislamiento de datos**: Todos los datos se filtran por `company_id`

### Menú Dinámico

- Carga desde API
- Jerarquía de módulos
- Permisos por módulo
- **Filtrado por compañía actual**

### Módulo de Configuración

- Gestión de usuarios
- Roles y permisos
- Temas del sistema
- Administración de menús
- Configuración del sistema

## Próximos Pasos

1. Completar implementación de datasources y repositories
2. Implementar Bloc de autenticación
3. Crear página de login
4. Implementar layout principal con menú dinámico
5. Crear módulos de configuración completos
6. Implementar routing con guards
