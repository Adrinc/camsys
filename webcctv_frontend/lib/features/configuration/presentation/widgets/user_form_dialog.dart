import 'dart:typed_data';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/system_user_model.dart';
import '../../services/user_service.dart';
import '../../services/tenant_service.dart';
import '../../services/role_service.dart';
import '../../../tenants/data/models/tenant_model.dart';
import '../../../../core/widgets/image_picker_widget.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

/// Diálogo para crear o editar usuario
class UserFormDialog extends StatefulWidget {
  final SystemUser? user;
  final VoidCallback? onSuccess;

  const UserFormDialog({
    super.key,
    this.user,
    this.onSuccess,
  });

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLoading = false;
  bool _isUploadingAvatar = false;
  bool _obscurePassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isUpdatingPassword = false;
  Uint8List? _avatarBytes;
  String? _currentAvatarUrl;
  final _userService = getIt<UserService>();
  final _tenantService = TenantService();
  final _roleService = getIt<RoleService>();

  List<TenantModel> _tenants = [];
  TenantModel? _selectedTenant;
  bool _loadingTenants = false;
  bool _isSuperAdmin =
      false; // Flag para saber si puede seleccionar cualquier tenant
  String? _fixedTenantId; // Tenant ID fijo para no-super-admins
  String? _fixedTenantName; // Nombre del tenant fijo para mostrar

  // Role management
  List<SystemUserRole> _availableRoles = [];
  SystemUserRole? _selectedRole;
  bool _loadingRoles = false;

  // Email validation
  String? _emailValidationError;
  bool _validatingEmail = false;
  Timer? _emailValidationTimer;

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _emailController.text = widget.user!.email;
      _firstNameController.text = widget.user!.firstName;
      _lastNameController.text = widget.user!.lastName;
      _phoneController.text = widget.user!.phone ?? '';
      _currentAvatarUrl = widget.user!.avatarUrl;
      // Set the current role if user has one
      if (widget.user!.roles != null && widget.user!.roles!.isNotEmpty) {
        _selectedRole = widget.user!.roles!.first;
      }
    }
    _checkSuperAdminStatus();
    _loadTenants();
    _loadRoles();
  }

  /// Verifica si el usuario actual tiene rol super_admin
  void _checkSuperAdminStatus() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final role = authState.user.role?.toLowerCase() ?? '';
      _isSuperAdmin = role == 'super_admin' ||
          role == 'superadmin' ||
          role == 'super administrador';
    }
  }

  Future<void> _loadTenants() async {
    setState(() {
      _loadingTenants = true;
    });

    try {
      final authState = context.read<AuthBloc>().state;

      // Si NO es super_admin, solo usar el tenant del usuario actual
      if (!_isSuperAdmin && authState is AuthAuthenticated) {
        final currentCompany = authState.user.currentCompany;
        _fixedTenantId = authState.user.companyId;
        _fixedTenantName = currentCompany?.name ?? 'Mi Empresa';

        setState(() {
          _loadingTenants = false;
        });
        return;
      }

      // Super admin puede ver todos los tenants
      final tenants = await _tenantService.getActiveTenants();
      setState(() {
        _tenants = tenants;
        // Si es edición, seleccionar el tenant del usuario
        if (widget.user != null) {
          _selectedTenant = tenants.firstWhere(
            (t) => t.id == widget.user!.tenantId,
            orElse: () => tenants.isNotEmpty ? tenants.first : tenants.first,
          );
        } else if (tenants.isNotEmpty) {
          _selectedTenant = tenants.first;
        }
        _loadingTenants = false;
      });
    } catch (e) {
      setState(() {
        _loadingTenants = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar tenants: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadRoles() async {
    setState(() {
      _loadingRoles = true;
    });

    try {
      final roles = await _roleService.getRoles();
      setState(() {
        _availableRoles = roles;
        // If editing and user has roles, find the matching role in the list
        if (widget.user != null &&
            widget.user!.roles != null &&
            widget.user!.roles!.isNotEmpty) {
          final userRoleId = widget.user!.roles!.first.id;
          _selectedRole = roles.firstWhere(
            (r) => r.id == userRoleId,
            orElse: () => roles.isNotEmpty ? roles.first : roles.first,
          );
        } else if (roles.isNotEmpty) {
          _selectedRole = roles.first;
        }
        _loadingRoles = false;
      });
    } catch (e) {
      setState(() {
        _loadingRoles = false;
      });
      if (mounted) {
        debugPrint('Error al cargar roles: $e');
      }
    }
  }

  IconData _getRoleIcon(String roleName) {
    switch (roleName.toLowerCase()) {
      case 'super_admin':
      case 'super admin':
      case 'superadmin':
        return Icons.security;
      case 'admin':
      case 'administrador':
        return Icons.admin_panel_settings;
      case 'operator':
      case 'operador':
        return Icons.engineering;
      case 'viewer':
      case 'visor':
        return Icons.visibility;
      default:
        return Icons.person;
    }
  }

  Color _getRoleColor(String roleName) {
    switch (roleName.toLowerCase()) {
      case 'super_admin':
      case 'super admin':
      case 'superadmin':
        return Colors.red;
      case 'admin':
      case 'administrador':
        return Colors.orange;
      case 'operator':
      case 'operador':
        return Colors.blue;
      case 'viewer':
      case 'visor':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailValidationTimer?.cancel();
    super.dispose();
  }

  Future<void> _validateEmailAvailability(String email) async {
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _emailValidationError = null;
      });
      return;
    }

    // Solo validar si es nuevo usuario (edición no valida)
    if (widget.user != null) {
      setState(() {
        _emailValidationError = null;
      });
      return;
    }

    setState(() {
      _validatingEmail = true;
    });

    try {
      // Por ahora, el backend valida automáticamente en el Register
      // Si el email existe, devuelve un error 400
      // Esta validación se haría con una llamada adicional al API si es necesario

      setState(() {
        _emailValidationError = null; // Email disponible
        _validatingEmail = false;
      });
    } catch (e) {
      setState(() {
        _emailValidationError = 'El correo electrónico ya está registrado';
        _validatingEmail = false;
      });
    }
  }

  Future<void> _changePassword() async {
    if (widget.user == null) {
      return;
    }

    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (newPassword.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La contraseña debe tener al menos 8 caracteres'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Las contraseñas no coinciden'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isUpdatingPassword = true;
    });

    try {
      await _userService.changePassword(
        widget.user!.id,
        newPassword,
      );

      _newPasswordController.clear();
      _confirmPasswordController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contraseña actualizada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar contraseña: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingPassword = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validar email duplicado si es nuevo usuario
    if (widget.user == null) {
      if (_emailValidationError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'El correo electrónico no está disponible: $_emailValidationError'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (widget.user == null) {
        // Determinar el tenantId a usar
        final String tenantIdToUse;
        if (_isSuperAdmin) {
          // Super admin debe seleccionar un tenant
          if (_selectedTenant == null) {
            setState(() {
              _isLoading = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Debe seleccionar un tenant'),
                backgroundColor: Colors.orange,
              ),
            );
            return;
          }
          tenantIdToUse = _selectedTenant!.id;
        } else {
          // No super admin: usar el tenant fijo
          if (_fixedTenantId == null) {
            setState(() {
              _isLoading = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: No se pudo determinar su empresa'),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }
          tenantIdToUse = _fixedTenantId!;
        }

        // Crear nuevo usuario
        final request = CreateUserRequest(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          tenantId: tenantIdToUse,
        );

        final newUser = await _userService.createUser(request);

        // Si hay avatar seleccionado, subirlo ahora
        if (_avatarBytes != null) {
          try {
            await _userService.uploadUserAvatar(
              newUser.id,
              _avatarBytes!,
              'avatar.png', // Nombre por defecto o generar uno
              description: 'Avatar de ${newUser.firstName} ${newUser.lastName}',
            );
          } catch (e) {
            // Si falla el avatar, no fallamos la creación del usuario, pero avisamos
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Usuario creado, pero error al subir avatar: $e'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        }

        // Asignar rol si se seleccionó uno
        if (_selectedRole != null) {
          try {
            await _userService.assignRole(newUser.id, _selectedRole!.id);
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Usuario creado, pero error al asignar rol: $e'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario creado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
          widget.onSuccess?.call();
        }
      } else {
        // Actualizar usuario existente
        final request = UpdateUserRequest(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
        );

        await _userService.updateUser(widget.user!.id, request);

        // Actualizar rol si cambió
        if (_selectedRole != null) {
          final currentUserRoles = widget.user!.roles;
          final currentRoleId =
              currentUserRoles != null && currentUserRoles.isNotEmpty
                  ? currentUserRoles.first.id
                  : null;

          // Solo actualizar si el rol cambió
          if (currentRoleId != _selectedRole!.id) {
            try {
              // Remover rol anterior si existe
              if (currentRoleId != null) {
                await _userService.removeRole(widget.user!.id, currentRoleId);
              }
              // Asignar nuevo rol
              await _userService.assignRole(widget.user!.id, _selectedRole!.id);
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Usuario actualizado, pero error al cambiar rol: $e'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario actualizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
          widget.onSuccess?.call();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleAvatarSelected(Uint8List bytes, String fileName) async {
    // Si es nuevo usuario, solo guardar localmente
    if (widget.user == null) {
      setState(() {
        _avatarBytes = bytes;
      });
      return;
    }

    // Si es edición, subir inmediatamente
    setState(() {
      _isUploadingAvatar = true;
      _avatarBytes = bytes;
    });

    try {
      final updatedUser = await _userService.uploadUserAvatar(
        widget.user!.id,
        bytes,
        fileName,
        description:
            'Avatar de ${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
      );

      setState(() {
        _currentAvatarUrl = updatedUser.avatarUrl ?? _currentAvatarUrl;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Avatar actualizado'),
            backgroundColor: Colors.green,
          ),
        );
        // Solo actualizar el avatar en el header si es el usuario logueado
        final authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated &&
            authState.user.id == widget.user?.id) {
          context.read<AuthBloc>().add(AvatarUpdated(updatedUser.avatarUrl));
        }
        widget.onSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Error al subir avatar';
        if (e is DioException && e.response?.data != null) {
          try {
            final errorData = e.response!.data;
            if (errorData is Map && errorData.containsKey('error')) {
              errorMessage = errorData['error'].toString();
            }
          } catch (_) {
            errorMessage = e.toString();
          }
        } else {
          errorMessage = e.toString();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAvatar = false;
        });
      }
    }
  }

  Future<void> _handleAvatarRemoved() async {
    // Si es nuevo usuario, solo limpiar localmente
    if (widget.user == null) {
      setState(() {
        _avatarBytes = null;
      });
      return;
    }

    setState(() {
      _isUploadingAvatar = true;
    });

    try {
      await _userService.deleteUserAvatar(widget.user!.id);
      setState(() {
        _avatarBytes = null;
        _currentAvatarUrl = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Avatar eliminado'),
            backgroundColor: Colors.green,
          ),
        );
        // Solo actualizar el avatar en el header si es el usuario logueado
        final authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated &&
            authState.user.id == widget.user?.id) {
          context.read<AuthBloc>().add(const AvatarUpdated(null));
        }
        widget.onSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().contains('404')
                  ? 'Endpoint no implementado aún en backend. El servidor debe exponer DELETE /auth/users/{id}/profile-image'
                  : 'Error al eliminar avatar: $e',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAvatar = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.user != null;
    final iconColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Dialog(
      child: SizedBox(
        width: 700,
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // Header sticky
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar Usuario' : 'Nuevo Usuario',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed:
                        _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _save,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isEditing ? 'Actualizar' : 'Crear'),
                  ),
                ],
              ),
            ),
            // Body scrollable
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Email (solo lectura si es edición)
                        TextFormField(
                          controller: _emailController,
                          enabled: !isEditing,
                          decoration: InputDecoration(
                            labelText: 'Correo Electrónico',
                            prefixIcon: const Icon(Icons.email),
                            border: const OutlineInputBorder(),
                            errorText: _emailValidationError,
                            suffixIcon: _validatingEmail
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                  )
                                : _emailValidationError == null &&
                                        !isEditing &&
                                        _emailController.text.isNotEmpty
                                    ? const Icon(Icons.check_circle,
                                        color: Colors.green)
                                    : null,
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'El correo es requerido';
                            }
                            if (!value.contains('@')) {
                              return 'Correo inválido';
                            }
                            if (_emailValidationError != null && !isEditing) {
                              return _emailValidationError;
                            }
                            return null;
                          },
                          onChanged: (value) {
                            // Cancelar validación anterior
                            _emailValidationTimer?.cancel();

                            // Debounce de 800ms
                            _emailValidationTimer = Timer(
                              const Duration(milliseconds: 800),
                              () {
                                _validateEmailAvailability(value.trim());
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        // Contraseña (solo para nuevo usuario)
                        if (!isEditing) ...[
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: iconColor,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'La contraseña es requerida';
                              }
                              if (value.length < 8) {
                                return 'La contraseña debe tener al menos 8 caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Nombre
                        TextFormField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre',
                            prefixIcon: Icon(Icons.person),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'El nombre es requerido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // Apellido
                        TextFormField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(
                            labelText: 'Apellido',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'El apellido es requerido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // Teléfono
                        TextFormField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: 'Teléfono (opcional)',
                            prefixIcon: Icon(Icons.phone),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),
                        if (isEditing) ...[
                          Text(
                            'Seguridad',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _newPasswordController,
                            obscureText: _obscureNewPassword,
                            decoration: InputDecoration(
                              labelText: 'Nueva contraseña',
                              prefixIcon: const Icon(Icons.lock_reset),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureNewPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: iconColor,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureNewPassword = !_obscureNewPassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                              helperText:
                                  'Mínimo 8 caracteres. Solo se cambia si se envía.',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            decoration: InputDecoration(
                              labelText: 'Confirmar nueva contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: iconColor,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton.icon(
                              onPressed:
                                  _isUpdatingPassword ? null : _changePassword,
                              icon: _isUpdatingPassword
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.save),
                              label: Text(_isUpdatingPassword
                                  ? 'Guardando...'
                                  : 'Actualizar contraseña'),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Avatar del usuario
                        Row(
                          children: [
                            const Icon(Icons.image_outlined),
                            const SizedBox(width: 8),
                            Text(
                              'Avatar del usuario',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Spacer(),
                            if (_isUploadingAvatar)
                              const SizedBox(
                                height: 16,
                                width: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ImagePickerWidget(
                          imageBytes: _avatarBytes,
                          existingImageUrl: _currentAvatarUrl,
                          onImageSelected: _isUploadingAvatar
                              ? (_, __) {}
                              : _handleAvatarSelected,
                          onImageRemoved:
                              _isUploadingAvatar ? () {} : _handleAvatarRemoved,
                          selectButtonText: 'Seleccionar avatar',
                        ),
                        const SizedBox(height: 16),
                        // Selector de Tenant (solo para nuevo usuario)
                        if (!isEditing) ...[
                          _loadingTenants
                              ? const LinearProgressIndicator()
                              : _isSuperAdmin
                                  // Super admin puede seleccionar cualquier tenant
                                  ? DropdownButtonFormField<TenantModel>(
                                      initialValue: _selectedTenant,
                                      decoration: const InputDecoration(
                                        labelText: 'Tenant/Compañía *',
                                        prefixIcon: Icon(Icons.business),
                                        border: OutlineInputBorder(),
                                        helperText:
                                            'Seleccione el tenant al que pertenece el usuario',
                                      ),
                                      items: _tenants.map((tenant) {
                                        return DropdownMenuItem<TenantModel>(
                                          value: tenant,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (tenant.logoUrl != null)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          right: 8),
                                                  child: Image.network(
                                                    tenant.logoUrl!,
                                                    width: 24,
                                                    height: 24,
                                                    errorBuilder: (context,
                                                            error,
                                                            stackTrace) =>
                                                        const SizedBox(),
                                                  ),
                                                ),
                                              Flexible(
                                                child: Text(
                                                  tenant.name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (tenant) {
                                        setState(() {
                                          _selectedTenant = tenant;
                                        });
                                      },
                                      validator: (value) {
                                        if (value == null) {
                                          return 'Debe seleccionar un tenant';
                                        }
                                        return null;
                                      },
                                    )
                                  // No super admin: mostrar el tenant fijo (solo lectura)
                                  : TextFormField(
                                      initialValue:
                                          _fixedTenantName ?? 'Mi Empresa',
                                      decoration: const InputDecoration(
                                        labelText: 'Empresa',
                                        prefixIcon: Icon(Icons.business),
                                        border: OutlineInputBorder(),
                                        helperText:
                                            'El usuario será creado en su empresa',
                                      ),
                                      enabled:
                                          false, // Campo deshabilitado (solo lectura)
                                    ),
                          const SizedBox(height: 24),
                        ],
                        // Selector de Rol (para nuevo usuario y edición)
                        _loadingRoles
                            ? const LinearProgressIndicator()
                            : DropdownButtonFormField<SystemUserRole>(
                                initialValue: _selectedRole,
                                decoration: const InputDecoration(
                                  labelText: 'Rol *',
                                  prefixIcon: Icon(Icons.admin_panel_settings),
                                  border: OutlineInputBorder(),
                                  helperText: 'Seleccione el rol del usuario',
                                ),
                                items: _availableRoles.map((role) {
                                  return DropdownMenuItem<SystemUserRole>(
                                    value: role,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _getRoleIcon(role.name),
                                          size: 20,
                                          color: _getRoleColor(role.name),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            role.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (role) {
                                  setState(() {
                                    _selectedRole = role;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Debe seleccionar un rol';
                                  }
                                  return null;
                                },
                              ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
