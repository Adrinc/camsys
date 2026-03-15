import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:csv/csv.dart';
import '../providers/inventory_provider.dart';
import '../../data/models/import_batch_model.dart';

/// Página de importación masiva de inventario
class ImportPage extends StatefulWidget {
  const ImportPage({super.key});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  int _currentStep = 0;

  // Paso 1: Selección de archivo
  PlatformFile? _selectedFile;
  List<List<dynamic>>? _parsedData;
  List<String>? _headers;

  // Paso 2: Configuración
  String _targetTable = 'cameras';
  final Map<String, String> _columnMapping = {};

  // Paso 3: Validación
  ImportValidationResult? _validationResult;
  bool _isValidating = false;

  // Paso 4: Importación
  bool _isImporting = false;
  ImportBatchModel? _createdBatch;

  final List<String> _cameraFields = [
    'name',
    'code',
    'camera_type',
    'camera_model_name',
    'ip_address',
    'mac_address',
    'resolution',
    'ips',
    'bitrate_kbps',
    'serial_number',
    'area',
    'zone',
    'project',
    'notes',
  ];

  final List<String> _nvrFields = [
    'name',
    'code',
    'vms_server_id',
    'edition',
    'vms_version',
    'camera_channels',
    'model',
    'service_tag',
    'processor',
    'ram_gb',
    'os_name',
    'ip_address',
    'mac_address',
    'total_storage_tb',
    'notes',
  ];

  List<String> get _availableFields =>
      _targetTable == 'cameras' ? _cameraFields : _nvrFields;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Importar Inventario'),
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: _onStepContinue,
        onStepCancel: _onStepCancel,
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
              children: [
                if (_currentStep < 3)
                  ElevatedButton(
                    onPressed: details.onStepContinue,
                    child: Text(_currentStep == 2 ? 'Validar' : 'Continuar'),
                  ),
                if (_currentStep == 3 && _validationResult?.isValid == true)
                  ElevatedButton(
                    onPressed: _isImporting ? null : _startImport,
                    child: _isImporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Iniciar Importación'),
                  ),
                const SizedBox(width: 12),
                if (_currentStep > 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: const Text('Atrás'),
                  ),
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Seleccionar Archivo'),
            subtitle: _selectedFile != null ? Text(_selectedFile!.name) : null,
            content: _buildFileSelectionStep(),
            isActive: _currentStep >= 0,
            state:
                _selectedFile != null ? StepState.complete : StepState.indexed,
          ),
          Step(
            title: const Text('Configurar Importación'),
            subtitle: _columnMapping.isNotEmpty
                ? Text('${_columnMapping.length} columnas mapeadas')
                : null,
            content: _buildConfigurationStep(),
            isActive: _currentStep >= 1,
            state: _columnMapping.isNotEmpty
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Validar Datos'),
            content: _buildValidationStep(),
            isActive: _currentStep >= 2,
            state: _validationResult?.isValid == true
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Importar'),
            content: _buildImportStep(),
            isActive: _currentStep >= 3,
            state:
                _createdBatch != null ? StepState.complete : StepState.indexed,
          ),
        ],
      ),
    );
  }

  Widget _buildFileSelectionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Selecciona un archivo CSV o Excel con los datos a importar.',
          style: TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 16),

        // Botón para seleccionar archivo
        OutlinedButton.icon(
          onPressed: _pickFile,
          icon: const Icon(Icons.upload_file),
          label: Text(_selectedFile == null
              ? 'Seleccionar Archivo'
              : 'Cambiar Archivo'),
        ),

        if (_selectedFile != null) ...[
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                _selectedFile!.extension == 'csv'
                    ? Icons.description
                    : Icons.table_chart,
                color: Colors.green,
              ),
              title: Text(_selectedFile!.name),
              subtitle: Text(
                '${(_selectedFile!.size / 1024).toStringAsFixed(2)} KB',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _selectedFile = null;
                    _parsedData = null;
                    _headers = null;
                  });
                },
              ),
            ),
          ),
        ],

        if (_parsedData != null) ...[
          const SizedBox(height: 16),
          Text(
            'Se encontraron ${_parsedData!.length - 1} registros',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),

          // Vista previa de los primeros registros
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns:
                      _headers!.map((h) => DataColumn(label: Text(h))).toList(),
                  rows: _parsedData!
                      .skip(1)
                      .take(3)
                      .map((row) => DataRow(
                            cells: row
                                .map((cell) => DataCell(
                                      Text(
                                        cell.toString(),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                          ))
                      .toList(),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConfigurationStep() {
    if (_headers == null) {
      return const Text('Primero selecciona un archivo');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selector de tipo de datos
        DropdownButtonFormField<String>(
          initialValue: _targetTable,
          decoration: const InputDecoration(
            labelText: 'Tipo de datos a importar',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'cameras', child: Text('Cámaras')),
            DropdownMenuItem(
                value: 'nvr_servers', child: Text('Servidores NVR')),
          ],
          onChanged: (value) {
            setState(() {
              _targetTable = value!;
              _columnMapping.clear();
            });
          },
        ),
        const SizedBox(height: 24),

        // Mapeo de columnas
        Text(
          'Mapeo de Columnas',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Indica qué campo del sistema corresponde a cada columna del archivo',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 16),

        ..._headers!.map((header) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(header),
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.arrow_forward, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _columnMapping[header],
                    decoration: const InputDecoration(
                      hintText: 'Seleccionar campo',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('- Ignorar -')),
                      ..._availableFields.map((field) => DropdownMenuItem(
                            value: field,
                            child: Text(_getFieldDisplayName(field)),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() {
                        if (value == null) {
                          _columnMapping.remove(header);
                        } else {
                          _columnMapping[header] = value;
                        }
                      });
                    },
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildValidationStep() {
    if (_isValidating) {
      return const Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Validando datos...'),
          ],
        ),
      );
    }

    if (_validationResult == null) {
      return const Text('Presiona "Validar" para verificar los datos');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Estado general
        Card(
          color: _validationResult!.isValid ? Colors.green[50] : Colors.red[50],
          child: ListTile(
            leading: Icon(
              _validationResult!.isValid ? Icons.check_circle : Icons.error,
              color: _validationResult!.isValid ? Colors.green : Colors.red,
            ),
            title: Text(
              _validationResult!.isValid
                  ? 'Validación exitosa'
                  : 'Se encontraron errores',
            ),
            subtitle: Text(
              '${_validationResult!.errors.length} errores, '
              '${_validationResult!.warnings.length} advertencias',
            ),
          ),
        ),

        // Errores
        if (_validationResult!.errors.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Errores',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.red,
                ),
          ),
          const SizedBox(height: 8),
          ..._validationResult!.errors.map((error) => Card(
                child: ListTile(
                  leading: const Icon(Icons.error, color: Colors.red),
                  title: Text(error.message),
                  subtitle: Text(
                    error.row != null
                        ? 'Fila ${error.row}, Columna: ${error.column}'
                        : 'Columna: ${error.column}',
                  ),
                ),
              )),
        ],

        // Advertencias
        if (_validationResult!.warnings.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Advertencias',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.orange,
                ),
          ),
          const SizedBox(height: 8),
          ..._validationResult!.warnings.map((warning) => Card(
                child: ListTile(
                  leading: const Icon(Icons.warning, color: Colors.orange),
                  title: Text(warning.message),
                  subtitle:
                      warning.row != null ? Text('Fila ${warning.row}') : null,
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildImportStep() {
    if (_createdBatch != null) {
      return Column(
        children: [
          const Icon(Icons.check_circle, size: 64, color: Colors.green),
          const SizedBox(height: 16),
          Text(
            'Importación iniciada',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text('ID del lote: ${_createdBatch!.id}'),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver al Inventario'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Resumen de la importación:',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16),
        _buildSummaryRow('Archivo', _selectedFile?.name ?? '-'),
        _buildSummaryRow(
            'Tipo', _targetTable == 'cameras' ? 'Cámaras' : 'Servidores NVR'),
        _buildSummaryRow('Registros', '${(_parsedData?.length ?? 1) - 1}'),
        _buildSummaryRow('Columnas mapeadas', '${_columnMapping.length}'),
        const SizedBox(height: 16),
        const Text(
          'Presiona "Iniciar Importación" para comenzar el proceso.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

  String _getFieldDisplayName(String field) {
    final names = {
      'name': 'Nombre',
      'code': 'Código',
      'camera_type': 'Tipo de cámara',
      'camera_model_name': 'Modelo de cámara',
      'ip_address': 'Dirección IP',
      'mac_address': 'Dirección MAC',
      'resolution': 'Resolución',
      'ips': 'IPS',
      'bitrate_kbps': 'Bitrate (kbps)',
      'serial_number': 'Número de serie',
      'area': 'Área',
      'zone': 'Zona',
      'project': 'Proyecto',
      'notes': 'Notas',
      'vms_server_id': 'ID del servidor VMS',
      'edition': 'Edición',
      'vms_version': 'Versión VMS',
      'camera_channels': 'Canales de cámara',
      'model': 'Modelo',
      'service_tag': 'Service Tag',
      'processor': 'Procesador',
      'ram_gb': 'RAM (GB)',
      'os_name': 'Sistema Operativo',
      'total_storage_tb': 'Almacenamiento (TB)',
    };
    return names[field] ?? field;
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      setState(() {
        _selectedFile = file;
      });

      if (file.extension == 'csv') {
        await _parseCSV(file);
      } else {
        // Para Excel, necesitaríamos una librería adicional
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Por ahora solo se soporta CSV. Soporte para Excel próximamente.'),
            ),
          );
        }
      }
    }
  }

  Future<void> _parseCSV(PlatformFile file) async {
    try {
      final bytes = file.bytes;
      if (bytes == null) return;

      final csvString = utf8.decode(bytes);
      final rows = const CsvToListConverter().convert(csvString);

      if (rows.isNotEmpty) {
        setState(() {
          _headers = rows.first.map((e) => e.toString()).toList();
          _parsedData = rows;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al parsear CSV: $e')),
      );
    }
  }

  void _onStepContinue() {
    if (_currentStep == 0) {
      if (_selectedFile == null || _parsedData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona un archivo primero')),
        );
        return;
      }
    } else if (_currentStep == 1) {
      if (_columnMapping.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mapea al menos una columna')),
        );
        return;
      }
    } else if (_currentStep == 2) {
      _validateData();
      return;
    }

    setState(() {
      if (_currentStep < 3) {
        _currentStep++;
      }
    });
  }

  void _onStepCancel() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  Future<void> _validateData() async {
    setState(() => _isValidating = true);

    try {
      final provider = context.read<InventoryProvider>();

      // Preparar datos de muestra para validación
      final sampleData = _parsedData!.skip(1).take(5).map((row) {
        final Map<String, dynamic> rowMap = {};
        for (int i = 0; i < _headers!.length; i++) {
          rowMap[_headers![i]] = row.length > i ? row[i] : null;
        }
        return rowMap;
      }).toList();

      final result = await provider.validateImportData(
        targetTable: _targetTable,
        columnMapping: _columnMapping,
        sampleData: sampleData,
      );

      setState(() {
        _validationResult = result;
        _isValidating = false;
        if (result?.isValid == true) {
          _currentStep = 3;
        }
      });
    } catch (e) {
      setState(() => _isValidating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error de validación: $e')),
        );
      }
    }
  }

  Future<void> _startImport() async {
    setState(() => _isImporting = true);

    try {
      final provider = context.read<InventoryProvider>();

      // Convertir datos a formato esperado
      final data = _parsedData!.skip(1).map((row) {
        final Map<String, dynamic> rowMap = {};
        for (int i = 0; i < _headers!.length; i++) {
          rowMap[_headers![i]] = row.length > i ? row[i] : null;
        }
        return rowMap;
      }).toList();

      final batch = await provider.createImportBatch(
        batchName: 'Importación ${DateTime.now().toString().substring(0, 16)}',
        sourceType: 'csv',
        sourceFilename: _selectedFile!.name,
        targetTable: _targetTable,
        columnMapping: _columnMapping,
        data: data,
      );

      if (batch != null) {
        // Iniciar procesamiento
        await provider.processImportBatch(batch.id);

        setState(() {
          _createdBatch = batch;
          _isImporting = false;
        });
      }
    } catch (e) {
      setState(() => _isImporting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al importar: $e')),
        );
      }
    }
  }
}
