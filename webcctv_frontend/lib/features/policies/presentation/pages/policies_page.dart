import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/token_manager.dart';

class PoliciesPage extends StatefulWidget {
  const PoliciesPage({super.key});

  @override
  State<PoliciesPage> createState() => _PoliciesPageState();
}

class _PoliciesPageState extends State<PoliciesPage> {
  final Dio _dio = Dio();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await TokenManager.getToken();
      final response = await _dio.get(
        '${AppConfig.baseUrl}/policies',
        options: Options(headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );
      setState(() {
        _items = response.data is List
            ? response.data as List<dynamic>
            : (response.data['data'] as List<dynamic>? ?? []);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const _CreatePolicyDialog(),
    );
    if (result == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Text('Pólizas',
                    style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _openCreateDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva Póliza'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator())),
            if (_error != null && !_loading)
              Expanded(
                child: Center(
                  child: Text('Error cargando pólizas: $_error'),
                ),
              ),
            if (!_loading && _error == null)
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = _items[index] as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          title: Text(
                              p['policy_number']?.toString() ?? 'Sin número'),
                          subtitle: Text(
                            '${p['client_name'] ?? 'Sin cliente'} · ${p['vendor'] ?? 'Sin proveedor'}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text((p['status'] ?? 'unknown').toString()),
                              Text(
                                '\$${(p['monthly_payment'] ?? 0).toString()}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CreatePolicyDialog extends StatefulWidget {
  const _CreatePolicyDialog();

  @override
  State<_CreatePolicyDialog> createState() => _CreatePolicyDialogState();
}

class _CreatePolicyDialogState extends State<_CreatePolicyDialog> {
  final _form = GlobalKey<FormState>();
  final _dio = Dio();
  final _policyNumber = TextEditingController();
  final _clientId = TextEditingController();
  final _siteId = TextEditingController();
  final _vendor = TextEditingController();
  final _contractType = TextEditingController();
  final _monthlyPayment = TextEditingController(text: '0');
  final _startDate =
      TextEditingController(text: DateTime.now().toString().substring(0, 10));
  final _endDate = TextEditingController(
    text: DateTime.now()
        .add(const Duration(days: 365))
        .toString()
        .substring(0, 10),
  );
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Crear Póliza'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                    controller: _policyNumber,
                    decoration:
                        const InputDecoration(labelText: 'Número de póliza *'),
                    validator: _required),
                TextFormField(
                    controller: _clientId,
                    decoration: const InputDecoration(labelText: 'Client ID *'),
                    validator: _required),
                TextFormField(
                    controller: _siteId,
                    decoration: const InputDecoration(labelText: 'Site ID *'),
                    validator: _required),
                TextFormField(
                    controller: _vendor,
                    decoration: const InputDecoration(labelText: 'Proveedor')),
                TextFormField(
                    controller: _contractType,
                    decoration:
                        const InputDecoration(labelText: 'Tipo de contrato')),
                TextFormField(
                    controller: _monthlyPayment,
                    decoration:
                        const InputDecoration(labelText: 'Pago mensual *'),
                    keyboardType: TextInputType.number,
                    validator: _required),
                TextFormField(
                    controller: _startDate,
                    decoration: const InputDecoration(
                        labelText: 'Inicio (YYYY-MM-DD) *'),
                    validator: _required),
                TextFormField(
                    controller: _endDate,
                    decoration:
                        const InputDecoration(labelText: 'Fin (YYYY-MM-DD) *'),
                    validator: _required),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _submitting ? null : () => Navigator.pop(context, false),
            child: const Text('Cancelar')),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }

  String? _required(String? value) =>
      value == null || value.isEmpty ? 'Requerido' : null;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final token = await TokenManager.getToken();
      await _dio.post(
        '${AppConfig.baseUrl}/policies',
        data: {
          'policy_number': _policyNumber.text,
          'client_id': _clientId.text,
          'site_id': _siteId.text,
          'status': 'active',
          'start_date': _startDate.text,
          'end_date': _endDate.text,
          'monthly_payment': double.tryParse(_monthlyPayment.text) ?? 0,
          'vendor': _vendor.text.isNotEmpty ? _vendor.text : null,
          'contract_type':
              _contractType.text.isNotEmpty ? _contractType.text : null,
          'coverage_json': <String, dynamic>{},
          'metadata': <String, dynamic>{},
        },
        options: Options(headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        }),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo crear la póliza')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
