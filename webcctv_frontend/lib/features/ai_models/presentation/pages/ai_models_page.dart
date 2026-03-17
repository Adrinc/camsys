import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/ai_model_model.dart';
import '../providers/ai_model_provider.dart' as ai_provider;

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
      context.read<ai_provider.AIModelManagementProvider>().loadModels();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelos de IA'),
        actions: [
          IconButton(
            onPressed: () {
              context
                  .read<ai_provider.AIModelManagementProvider>()
                  .loadModels();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Consumer<ai_provider.AIModelManagementProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.models.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.models.isEmpty) {
            return _ErrorState(
              message: provider.error!,
              onRetry: provider.loadModels,
            );
          }

          return Column(
            children: [
              _StatsRow(models: provider.models),
              const Divider(height: 1),
              Expanded(
                child: provider.models.isEmpty
                    ? const Center(
                        child: Text('No hay configuraciones de modelos de IA'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.models.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AIModelFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo modelo'),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final List<AIModelModel> models;

  const _StatsRow({required this.models});

  @override
  Widget build(BuildContext context) {
    final activeCount = models.where((m) => m.isActive).length;
    final defaultCount = models.where((m) => m.isDefault).length;
    final providers = models.map((m) => m.provider).toSet().length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _StatCard(
            title: 'Total',
            value: models.length.toString(),
            icon: Icons.psychology,
            color: Colors.blue,
          ),
          const SizedBox(width: 12),
          _StatCard(
            title: 'Activos',
            value: activeCount.toString(),
            icon: Icons.check_circle,
            color: Colors.green,
          ),
          const SizedBox(width: 12),
          _StatCard(
            title: 'Providers',
            value: providers.toString(),
            icon: Icons.hub,
            color: Colors.orange,
          ),
          const SizedBox(width: 12),
          _StatCard(
            title: 'Default',
            value: defaultCount.toString(),
            icon: Icons.star,
            color: Colors.amber.shade700,
          ),
        ],
      ),
    );
  }
}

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
              Icon(icon, color: color),
              const SizedBox(height: 12),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }
}

class _AIModelCard extends StatelessWidget {
  final AIModelModel model;

  const _AIModelCard({required this.model});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ai_provider.AIModelManagementProvider>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            model.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          _chip(
                            label: model.provider.toUpperCase(),
                            color: Colors.blue.shade100,
                          ),
                          if (model.isDefault)
                            _chip(
                              label: 'Default',
                              color: Colors.amber.shade100,
                            ),
                          _chip(
                            label: model.isActive ? 'Activo' : 'Inactivo',
                            color: model.isActive
                                ? Colors.green.shade100
                                : Colors.grey.shade300,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(model.modelName),
                      if (model.description != null &&
                          model.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          model.description!,
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    switch (value) {
                      case 'edit':
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AIModelFormPage(model: model),
                          ),
                        );
                        break;
                      case 'default':
                        await provider.setDefaultModel(model.id);
                        break;
                      case 'toggle':
                        await provider.toggleActive(model.id, !model.isActive);
                        break;
                      case 'delete':
                        await _confirmDelete(context, provider, model);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Editar'),
                    ),
                    if (!model.isDefault)
                      const PopupMenuItem(
                        value: 'default',
                        child: Text('Marcar default'),
                      ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(model.isActive ? 'Desactivar' : 'Activar'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Eliminar'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _meta('Endpoint', model.apiEndpoint ?? 'default'),
                _meta('Version API', model.apiVersion ?? 'default'),
                _meta('API Key', model.hasApiKey ? 'configurada' : 'pendiente'),
                _meta(
                  'Temp.',
                  model.defaultTemperature?.toStringAsFixed(2) ?? '-',
                ),
                _meta('Max tokens', model.defaultMaxTokens?.toString() ?? '-'),
                _meta(
                  'Req/dia',
                  model.maxRequestsPerDay?.toString() ?? '-',
                ),
                _meta(
                  'Req/hora',
                  model.maxRequestsPerHour?.toString() ?? '-',
                ),
                _meta(
                  'Budget USD',
                  model.monthlyBudgetUsd?.toStringAsFixed(2) ?? '-',
                ),
              ],
            ),
            if (model.systemPrompt != null) ...[
              const SizedBox(height: 16),
              Text(
                'Prompt de sistema',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                model.systemPrompt!,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _chip({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  static Widget _meta(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text('$label: $value'),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ai_provider.AIModelManagementProvider provider,
    AIModelModel model,
  ) async {
    final shouldDelete = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Eliminar modelo'),
            content: Text('¿Eliminar "${model.name}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldDelete) return;
    await provider.deleteModel(model.id);
  }
}

class AIModelFormPage extends StatefulWidget {
  final AIModelModel? model;

  const AIModelFormPage({super.key, this.model});

  @override
  State<AIModelFormPage> createState() => _AIModelFormPageState();
}

class _AIModelFormPageState extends State<AIModelFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _providerController;
  late TextEditingController _modelNameController;
  late TextEditingController _apiKeyController;
  late TextEditingController _apiEndpointController;
  late TextEditingController _apiVersionController;
  late TextEditingController _defaultTemperatureController;
  late TextEditingController _defaultTopPController;
  late TextEditingController _defaultMaxTokensController;
  late TextEditingController _maxTokensPerRequestController;
  late TextEditingController _maxRequestsPerDayController;
  late TextEditingController _maxRequestsPerHourController;
  late TextEditingController _monthlyBudgetController;
  late TextEditingController _descriptionController;
  late TextEditingController _systemPromptController;

  bool _isActive = true;
  bool _isDefault = false;
  bool _supportsChat = true;
  bool _supportsStructuredOutput = true;

  @override
  void initState() {
    super.initState();
    final model = widget.model;
    _nameController = TextEditingController(text: model?.name ?? '');
    _providerController = TextEditingController(
      text: model?.provider.isNotEmpty == true ? model!.provider : 'anthropic',
    );
    _modelNameController = TextEditingController(text: model?.modelName ?? '');
    _apiKeyController = TextEditingController();
    _apiEndpointController =
        TextEditingController(text: model?.apiEndpoint ?? '');
    _apiVersionController =
        TextEditingController(text: model?.apiVersion ?? '2023-06-01');
    _defaultTemperatureController = TextEditingController(
      text: model?.defaultTemperature?.toString() ?? '0.2',
    );
    _defaultTopPController = TextEditingController(
      text: model?.defaultTopP?.toString() ?? '0.9',
    );
    _defaultMaxTokensController = TextEditingController(
      text: model?.defaultMaxTokens?.toString() ?? '1200',
    );
    _maxTokensPerRequestController = TextEditingController(
      text: model?.maxTokensPerRequest?.toString() ?? '',
    );
    _maxRequestsPerDayController = TextEditingController(
      text: model?.maxRequestsPerDay?.toString() ?? '',
    );
    _maxRequestsPerHourController = TextEditingController(
      text: model?.maxRequestsPerHour?.toString() ?? '',
    );
    _monthlyBudgetController = TextEditingController(
      text: model?.monthlyBudgetUsd?.toString() ?? '',
    );
    _descriptionController =
        TextEditingController(text: model?.description ?? '');
    _systemPromptController =
        TextEditingController(text: model?.systemPrompt ?? '');
    _isActive = model?.isActive ?? true;
    _isDefault = model?.isDefault ?? false;
    _supportsChat = model?.capabilities['chat'] as bool? ?? true;
    _supportsStructuredOutput =
        model?.capabilities['structured_output'] as bool? ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _providerController.dispose();
    _modelNameController.dispose();
    _apiKeyController.dispose();
    _apiEndpointController.dispose();
    _apiVersionController.dispose();
    _defaultTemperatureController.dispose();
    _defaultTopPController.dispose();
    _defaultMaxTokensController.dispose();
    _maxTokensPerRequestController.dispose();
    _maxRequestsPerDayController.dispose();
    _maxRequestsPerHourController.dispose();
    _monthlyBudgetController.dispose();
    _descriptionController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.model != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Modelo IA' : 'Nuevo Modelo IA'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
              ),
              validator: _requiredValidator,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _providerController.text,
                    decoration: const InputDecoration(
                      labelText: 'Provider',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'anthropic',
                        child: Text('Anthropic / Claude'),
                      ),
                      DropdownMenuItem(
                        value: 'openai',
                        child: Text('OpenAI'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        _providerController.text = value;
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _modelNameController,
                    decoration: const InputDecoration(
                      labelText: 'Model name',
                      hintText: 'claude-sonnet-4-20250514',
                      border: OutlineInputBorder(),
                    ),
                    validator: _requiredValidator,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _apiKeyController,
              decoration: InputDecoration(
                labelText: isEditing ? 'API Key nueva (opcional)' : 'API Key',
                hintText: isEditing && widget.model!.hasApiKey
                    ? 'Dejar en blanco para conservar la actual'
                    : null,
                border: const OutlineInputBorder(),
              ),
              obscureText: true,
              validator: (value) {
                if (!isEditing && (value == null || value.trim().isEmpty)) {
                  return 'La API key es requerida';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _apiEndpointController,
                    decoration: const InputDecoration(
                      labelText: 'API endpoint',
                      hintText: 'https://api.anthropic.com/v1',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _apiVersionController,
                    decoration: const InputDecoration(
                      labelText: 'API version',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _defaultTemperatureController,
                    decoration: const InputDecoration(
                      labelText: 'Temperatura',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _defaultTopPController,
                    decoration: const InputDecoration(
                      labelText: 'Top P',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _defaultMaxTokensController,
                    decoration: const InputDecoration(
                      labelText: 'Default max tokens',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _maxTokensPerRequestController,
                    decoration: const InputDecoration(
                      labelText: 'Max tokens/request',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _maxRequestsPerDayController,
                    decoration: const InputDecoration(
                      labelText: 'Max req/dia',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _maxRequestsPerHourController,
                    decoration: const InputDecoration(
                      labelText: 'Max req/hora',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _monthlyBudgetController,
              decoration: const InputDecoration(
                labelText: 'Presupuesto mensual USD',
                border: OutlineInputBorder(),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripcion',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _systemPromptController,
              decoration: const InputDecoration(
                labelText: 'Prompt de sistema opcional',
                border: OutlineInputBorder(),
              ),
              maxLines: 6,
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              value: _supportsChat,
              onChanged: (value) {
                setState(() => _supportsChat = value ?? true);
              },
              title: const Text('Capacidad de chat'),
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              value: _supportsStructuredOutput,
              onChanged: (value) {
                setState(() => _supportsStructuredOutput = value ?? true);
              },
              title: const Text('Structured output'),
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
              title: const Text('Activo'),
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: _isDefault,
              onChanged: (value) => setState(() => _isDefault = value),
              title: const Text('Modelo default del tenant'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _handleSubmit,
              child: Text(isEditing ? 'Guardar cambios' : 'Crear modelo'),
            ),
          ],
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final provider = context.read<ai_provider.AIModelManagementProvider>();
    final capabilities = <String, dynamic>{
      'chat': _supportsChat,
      'structured_output': _supportsStructuredOutput,
    };
    final settings = <String, dynamic>{};
    if (_systemPromptController.text.trim().isNotEmpty) {
      settings['system_prompt'] = _systemPromptController.text.trim();
    }

    final request = UpdateAIModelRequest(
      name: _nameController.text.trim(),
      provider: _providerController.text.trim(),
      modelName: _modelNameController.text.trim(),
      apiKeyEncrypted: _apiKeyController.text.trim().isEmpty
          ? null
          : _apiKeyController.text.trim(),
      apiEndpoint: _apiEndpointController.text.trim().isEmpty
          ? null
          : _apiEndpointController.text.trim(),
      apiVersion: _apiVersionController.text.trim().isEmpty
          ? null
          : _apiVersionController.text.trim(),
      defaultTemperature:
          double.tryParse(_defaultTemperatureController.text.trim()),
      defaultTopP: double.tryParse(_defaultTopPController.text.trim()),
      defaultMaxTokens: int.tryParse(_defaultMaxTokensController.text.trim()),
      maxTokensPerRequest: int.tryParse(
        _maxTokensPerRequestController.text.trim(),
      ),
      maxRequestsPerDay: int.tryParse(_maxRequestsPerDayController.text.trim()),
      maxRequestsPerHour: int.tryParse(
        _maxRequestsPerHourController.text.trim(),
      ),
      monthlyBudgetUsd: double.tryParse(_monthlyBudgetController.text.trim()),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      capabilities: capabilities,
      settings: settings,
      isActive: _isActive,
      isDefault: _isDefault,
    );

    bool success;
    if (widget.model == null) {
      success = await provider.createModel(
        CreateAIModelRequest(
          name: request.name,
          provider: request.provider,
          modelName: request.modelName,
          apiKeyEncrypted: request.apiKeyEncrypted,
          apiEndpoint: request.apiEndpoint,
          apiVersion: request.apiVersion,
          defaultTemperature: request.defaultTemperature,
          defaultTopP: request.defaultTopP,
          defaultMaxTokens: request.defaultMaxTokens,
          maxTokensPerRequest: request.maxTokensPerRequest,
          maxRequestsPerDay: request.maxRequestsPerDay,
          maxRequestsPerHour: request.maxRequestsPerHour,
          monthlyBudgetUsd: request.monthlyBudgetUsd,
          description: request.description,
          capabilities: request.capabilities,
          settings: request.settings,
          isActive: request.isActive,
          isDefault: request.isDefault,
        ),
      );
    } else {
      success = await provider.updateModel(widget.model!.id, request);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? widget.model == null
                  ? 'Modelo creado'
                  : 'Modelo actualizado'
              : provider.error ?? 'No se pudo guardar el modelo',
        ),
        backgroundColor: success ? null : Colors.red,
      ),
    );

    if (success) {
      Navigator.of(context).pop();
    }
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
