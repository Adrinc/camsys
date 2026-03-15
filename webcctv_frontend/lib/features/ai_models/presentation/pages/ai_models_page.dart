import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ai_model_provider.dart' as ai_provider;
import '../../data/models/ai_model_model.dart';

/// Página de gestión de modelos de IA
class AIModelsPage extends StatefulWidget {
  const AIModelsPage({super.key});

  @override
  State<AIModelsPage> createState() => _AIModelsPageState();
}

class _AIModelsPageState extends State<AIModelsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ai_provider.AIModelManagementProvider>(
        context,
        listen: false,
      );
      provider.loadModels();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelos de IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<ai_provider.AIModelManagementProvider>(
                context,
                listen: false,
              ).loadModels();
            },
          ),
        ],
      ),
      body: Consumer<ai_provider.AIModelManagementProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.models.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.models.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    provider.error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.loadModels(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Estadísticas
              _buildStats(provider),
              const Divider(),
              // Lista de modelos
              Expanded(
                child: provider.models.isEmpty
                    ? const Center(
                        child: Text('No hay modelos de IA disponibles'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.models.length,
                        itemBuilder: (context, index) {
                          final model = provider.models[index];
                          return _AIModelCard(model: model);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateModelDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStats(ai_provider.AIModelManagementProvider provider) {
    final totalModels = provider.models.length;
    final activeModels = provider.activeModels.length;
    final types = provider.models.map((m) => m.modelType).toSet().length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Total Modelos',
            value: totalModels.toString(),
            icon: Icons.psychology,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Activos',
            value: activeModels.toString(),
            icon: Icons.check_circle,
            color: Colors.green,
          ),
          const SizedBox(width: 16),
          _StatCard(
            title: 'Tipos',
            value: types.toString(),
            icon: Icons.category,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  void _showCreateModelDialog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AIModelFormPage(),
      ),
    );
  }
}

/// Tarjeta de modelo de IA
class _AIModelCard extends StatelessWidget {
  final AIModelModel model;

  const _AIModelCard({required this.model});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: model.isActive ? Colors.green : Colors.grey,
          child: const Icon(Icons.psychology, color: Colors.white),
        ),
        title: Text(
          model.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Versión: ${model.version}'),
            Text('Tipo: ${model.modelType}'),
            if (model.description != null) ...[
              const SizedBox(height: 4),
              Text(model.description!),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                if (model.isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Activo',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                if (model.accuracyScore != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Precisión: ${(model.accuracyScore! * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => AIModelFormPage(model: model),
                ),
              );
            } else if (value == 'delete') {
              _showDeleteConfirmation(context, model);
            } else if (value == 'test') {
              _testModel(context, model);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Editar'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'test',
              child: Row(
                children: [
                  Icon(Icons.play_arrow, size: 20),
                  SizedBox(width: 8),
                  Text('Probar'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Text('Eliminar', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, AIModelModel model) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar Modelo de IA'),
        content: Text('¿Está seguro de eliminar el modelo "${model.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final provider = Provider.of<ai_provider.AIModelManagementProvider>(
                context,
                listen: false,
              );
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await provider.deleteModel(model.id);

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }

              if (!context.mounted) return;

              if (success) {
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Modelo eliminado exitosamente'),
                  ),
                );
              } else {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(provider.error ?? 'Error al eliminar modelo'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _testModel(BuildContext context, AIModelModel model) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Probar Modelo'),
        content: Text('Probar modelo: ${model.name}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de estadística
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Página de formulario para crear/editar modelo de IA
class AIModelFormPage extends StatefulWidget {
  final AIModelModel? model;

  const AIModelFormPage({super.key, this.model});

  @override
  State<AIModelFormPage> createState() => _AIModelFormPageState();
}

class _AIModelFormPageState extends State<AIModelFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _versionController;
  late TextEditingController _modelTypeController;
  late TextEditingController _descriptionController;
  late TextEditingController _webhookUrlController;
  late TextEditingController _promptTemplateController;
  late TextEditingController _modelPathController;
  late TextEditingController _accuracyScoreController;
  late TextEditingController _trainingDateController;

  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    final model = widget.model;
    _nameController = TextEditingController(text: model?.name ?? '');
    _versionController = TextEditingController(text: model?.version ?? '');
    _modelTypeController = TextEditingController(text: model?.modelType ?? '');
    _descriptionController = TextEditingController(text: model?.description ?? '');
    _webhookUrlController = TextEditingController(text: model?.webhookUrl ?? '');
    _promptTemplateController = TextEditingController(text: model?.promptTemplate ?? '');
    _modelPathController = TextEditingController(text: model?.modelPath ?? '');
    _accuracyScoreController = TextEditingController(
      text: model?.accuracyScore?.toString() ?? '',
    );
    _trainingDateController = TextEditingController(text: model?.trainingDate ?? '');

    if (model != null) {
      _isActive = model.isActive;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _versionController.dispose();
    _modelTypeController.dispose();
    _descriptionController.dispose();
    _webhookUrlController.dispose();
    _promptTemplateController.dispose();
    _modelPathController.dispose();
    _accuracyScoreController.dispose();
    _trainingDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.model == null ? 'Crear Modelo de IA' : 'Editar Modelo de IA'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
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
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _versionController,
                    decoration: const InputDecoration(
                      labelText: 'Versión *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'La versión es requerida';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _modelTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de Modelo *',
                      hintText: 'weight_estimation',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El tipo es requerido';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _webhookUrlController,
              decoration: const InputDecoration(
                labelText: 'URL del Webhook',
                hintText: 'https://...',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _promptTemplateController,
              decoration: const InputDecoration(
                labelText: 'Template del Prompt',
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _modelPathController,
              decoration: const InputDecoration(
                labelText: 'Ruta del Modelo',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _accuracyScoreController,
                    decoration: const InputDecoration(
                      labelText: 'Precisión (0-1)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _trainingDateController,
                    decoration: const InputDecoration(
                      labelText: 'Fecha de Entrenamiento',
                      hintText: 'YYYY-MM-DD',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              title: const Text('Activo'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value;
                });
              },
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _handleSubmit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(widget.model == null ? 'Crear Modelo' : 'Guardar Cambios'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = Provider.of<ai_provider.AIModelManagementProvider>(
      context,
      listen: false,
    );
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    bool success;
    if (widget.model == null) {
      success = await provider.createModel(
        CreateAIModelRequest(
          name: _nameController.text.trim(),
          version: _versionController.text.trim(),
          modelType: _modelTypeController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          webhookUrl: _webhookUrlController.text.trim().isEmpty
              ? null
              : _webhookUrlController.text.trim(),
          promptTemplate: _promptTemplateController.text.trim().isEmpty
              ? null
              : _promptTemplateController.text.trim(),
          modelPath: _modelPathController.text.trim().isEmpty
              ? null
              : _modelPathController.text.trim(),
          accuracyScore: _accuracyScoreController.text.trim().isEmpty
              ? null
              : double.tryParse(_accuracyScoreController.text.trim()),
          trainingDate: _trainingDateController.text.trim().isEmpty
              ? null
              : _trainingDateController.text.trim(),
          isActive: _isActive,
        ),
      );
    } else {
      success = await provider.updateModel(
        widget.model!.id,
        UpdateAIModelRequest(
          name: _nameController.text.trim(),
          version: _versionController.text.trim(),
          modelType: _modelTypeController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          webhookUrl: _webhookUrlController.text.trim().isEmpty
              ? null
              : _webhookUrlController.text.trim(),
          promptTemplate: _promptTemplateController.text.trim().isEmpty
              ? null
              : _promptTemplateController.text.trim(),
          modelPath: _modelPathController.text.trim().isEmpty
              ? null
              : _modelPathController.text.trim(),
          accuracyScore: _accuracyScoreController.text.trim().isEmpty
              ? null
              : double.tryParse(_accuracyScoreController.text.trim()),
          trainingDate: _trainingDateController.text.trim().isEmpty
              ? null
              : _trainingDateController.text.trim(),
          isActive: _isActive,
        ),
      );
    }

    if (!mounted) return;

    if (success) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.model == null
                ? 'Modelo creado exitosamente'
                : 'Modelo actualizado exitosamente',
          ),
        ),
      );
      Navigator.of(context).pop();
    } else {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'Error al guardar modelo'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
