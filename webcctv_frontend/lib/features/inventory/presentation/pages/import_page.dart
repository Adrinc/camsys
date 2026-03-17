import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart' as xl;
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
  List<Map<String, dynamic>> _excelNvrData = [];
  List<Map<String, dynamic>> _excelCameraData = [];
  List<String> _excelSheetNames = [];
  Map<String, dynamic>? _assistantAnalysis;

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

  bool get _isExcelWorkbook =>
      _selectedFile != null &&
      (_selectedFile!.extension == 'xlsx' || _selectedFile!.extension == 'xls');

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
                if (_currentStep == 3 &&
                    (_validationResult?.isValid == true || _isExcelWorkbook))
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
                    _excelNvrData = [];
                    _excelCameraData = [];
                    _excelSheetNames = [];
                    _assistantAnalysis = null;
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

        if (_isExcelWorkbook &&
            (_excelNvrData.isNotEmpty || _excelCameraData.isNotEmpty)) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Plantilla Excel detectada',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text('NVRs encontrados: ${_excelNvrData.length}'),
                  Text('Cámaras encontradas: ${_excelCameraData.length}'),
                  const SizedBox(height: 8),
                  const Text(
                    'Este archivo se importará en modo automático: primero NVRs y después cámaras.',
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_isExcelWorkbook &&
            (_excelNvrData.isNotEmpty || _excelCameraData.isNotEmpty)) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Plantilla Excel detectada',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text('NVRs encontrados: ${_excelNvrData.length}'),
                  Text('Cámaras encontradas: ${_excelCameraData.length}'),
                  const SizedBox(height: 8),
                  const Text(
                    'Este archivo se importará en modo automático: primero NVRs y después cámaras.',
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_assistantAnalysis != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.amber[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Asistente de importación: ${_assistantAnalysis!['template_name'] ?? 'sin plantilla'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Confianza: ${((_assistantAnalysis!['confidence'] ?? 0.0) as num).toStringAsFixed(2)} | Modo: ${_assistantAnalysis!['mode'] ?? 'manual'}',
                  ),
                  if ((_assistantAnalysis!['model_used'] ?? '')
                      .toString()
                      .isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Modelo: ${_assistantAnalysis!['model_used']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                  if ((_assistantAnalysis!['analysis_id'] ?? '')
                      .toString()
                      .isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Análisis: ${_assistantAnalysis!['analysis_id']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 8),
                  ...((_assistantAnalysis!['findings'] as List?) ?? const [])
                      .map((finding) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('• $finding'),
                          )),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConfigurationStep() {
    if (_isExcelWorkbook) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El archivo Excel de Skyworks usa mapeo automático.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8),
          Text(
            'No necesitas asignar columnas manualmente. El sistema usará las hojas de NVRs y Cámaras para poblar inventario.',
          ),
        ],
      );
    }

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
    if (_isExcelWorkbook) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'El archivo Excel ya fue reconocido y normalizado.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8),
          Text(
            'La validación se realizará durante la creación y procesamiento de los lotes de importación.',
          ),
        ],
      );
    }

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
          'Tipo',
          _isExcelWorkbook
              ? 'Excel Skyworks (NVRs + Cámaras)'
              : (_targetTable == 'cameras' ? 'Cámaras' : 'Servidores NVR'),
        ),
        _buildSummaryRow(
          'Registros',
          _isExcelWorkbook
              ? '${_excelNvrData.length + _excelCameraData.length}'
              : '${(_parsedData?.length ?? 1) - 1}',
        ),
        _buildSummaryRow(
          'Columnas mapeadas',
          _isExcelWorkbook ? 'Automático' : '${_columnMapping.length}',
        ),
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
        await _parseExcel(file);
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
        await _analyzeWithAssistant(
          sourceFilename: file.name,
          sourceType: 'csv',
          headers: _headers,
          sampleData: rows.skip(1).take(3).map((row) {
            final map = <String, dynamic>{};
            for (int i = 0; i < _headers!.length; i++) {
              map[_headers![i]] = row.length > i ? row[i] : null;
            }
            return map;
          }).toList(),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al parsear CSV: $e')),
      );
    }
  }

  void _onStepContinue() {
    if (_currentStep == 0) {
      final hasExcelData = _isExcelWorkbook &&
          (_excelNvrData.isNotEmpty || _excelCameraData.isNotEmpty);
      if (_selectedFile == null || (_parsedData == null && !hasExcelData)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona un archivo primero')),
        );
        return;
      }
      if (hasExcelData) {
        setState(() => _currentStep = 3);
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

      if (_isExcelWorkbook) {
        await _startExcelImport(provider);
        setState(() => _isImporting = false);
        return;
      }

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

  Future<void> _parseExcel(PlatformFile file) async {
    try {
      final bytes = file.bytes;
      if (bytes == null) return;

      final workbook = xl.Excel.decodeBytes(bytes);
      _excelSheetNames = workbook.tables.keys.toList();
      final nvrRows = _extractSkyworksNvrs(workbook);
      final cameraRows = _extractSkyworksCameras(workbook);

      setState(() {
        _excelNvrData = nvrRows;
        _excelCameraData = cameraRows;
        _parsedData = null;
        _headers = null;
      });
      await _analyzeWithAssistant(
        sourceFilename: file.name,
        sourceType: 'excel',
        sheetNames: _excelSheetNames,
        sampleData: [...nvrRows.take(2), ...cameraRows.take(3)],
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al parsear Excel: $e')),
      );
    }
  }

  List<Map<String, dynamic>> _extractSkyworksNvrs(xl.Excel workbook) {
    final sheet = workbook.tables['NVRs'];
    if (sheet == null) return [];

    final rows = <Map<String, dynamic>>[];
    for (int i = 1; i < sheet.maxRows; i++) {
      final row = sheet.row(i);
      final name = _cellString(row, 0);
      if (name.isEmpty) continue;

      rows.add({
        'name': name,
        'code': name,
        'model': _cellString(row, 1),
        'location_description': _cellString(row, 2),
        'service_tag': _cellString(row, 3),
        'service_code': _cellString(row, 4),
        'launch_date': _cellString(row, 5),
        'warranty_expiry_date': _cellString(row, 6),
        'os_name': _cellString(row, 8),
        'ram_gb': _extractNumber(_cellString(row, 9)),
        'processor': _cellString(row, 10),
        'ip_address': _cellString(row, 12),
        'subnet_mask': _cellString(row, 13),
        'gateway': _cellString(row, 14),
        'mac_address': _cellString(row, 15),
        'recording_days': _extractNumber(_cellString(row, 20)),
        'total_licenses': _extractNumber(_cellString(row, 21)),
        'vms_version': _cellString(row, 22),
        'vms_server_id': _cellString(row, 23),
        'edition': _cellString(row, 24),
        'used_licenses': _extractNumber(_cellString(row, 25)),
        'camera_channels': _extractNumber(_cellString(row, 28)),
        'license_type': _cellString(row, 24),
        'license_expiry': 'ilimitada',
        'import_source': 'skyworks_excel',
        'sheet_name': 'NVRs',
        'project': 'Skyworks',
      });
    }
    return rows;
  }

  List<Map<String, dynamic>> _extractSkyworksCameras(xl.Excel workbook) {
    final rows = <Map<String, dynamic>>[];
    for (final sheetName in const ['Camaras P1', 'Camaras M3']) {
      final sheet = workbook.tables[sheetName];
      if (sheet == null) continue;

      for (int i = 1; i < sheet.maxRows; i++) {
        final row = sheet.row(i);
        final name = _cellString(row, 9);
        final ip = _cellString(row, 13);
        if (name.isEmpty && ip.isEmpty) continue;

        rows.add({
          'consecutive': _extractNumber(_cellString(row, 0)),
          'camera_type': _cellString(row, 1),
          'megapixels': _extractDecimal(_cellString(row, 2)),
          'area': _cellString(row, 4),
          'zone': _cellString(row, 5),
          'location_description': _cellString(row, 6),
          'nvr_ip_address': _cellString(row, 7),
          'nvr_name': _cellString(row, 8),
          'name': name,
          'camera_model_name': _cellString(row, 10),
          'generation': _cellString(row, 11),
          'ip_address': ip,
          'mac_address': _cellString(row, 14),
          'firmware_version': _cellString(row, 15),
          'serial_number': _cellString(row, 16),
          'bitrate_kbps': _extractNumber(_cellString(row, 17)),
          'resolution': _cellString(row, 18),
          'quality': _extractNumber(_cellString(row, 19)),
          'ips': _extractNumber(_cellString(row, 20)),
          'comments': _cellString(row, 21),
          'project': _cellString(row, 22).isNotEmpty
              ? _cellString(row, 22)
              : (sheetName.contains('P1') ? 'P1' : 'M3'),
          'import_source': 'skyworks_excel',
          'sheet_name': sheetName,
          'source_camera_type': _cellString(row, 10),
        });
      }
    }
    return rows;
  }

  Future<void> _startExcelImport(InventoryProvider provider) async {
    final batchPrefix = DateTime.now().toIso8601String().substring(0, 16);

    if (_excelNvrData.isNotEmpty) {
      final nvrBatch = await provider.createImportBatch(
        batchName: 'Skyworks NVRs $batchPrefix',
        sourceType: 'excel',
        sourceFilename: _selectedFile!.name,
        targetTable: 'nvr_servers',
        columnMapping: const {'name': 'name'},
        data: _excelNvrData,
      );
      if (nvrBatch != null) {
        await provider.processImportBatch(nvrBatch.id);
      }
    }

    if (_excelCameraData.isNotEmpty) {
      final cameraBatch = await provider.createImportBatch(
        batchName: 'Skyworks Camaras $batchPrefix',
        sourceType: 'excel',
        sourceFilename: _selectedFile!.name,
        targetTable: 'cameras',
        columnMapping: const {'name': 'name'},
        data: _excelCameraData,
      );
      if (cameraBatch != null) {
        await provider.processImportBatch(cameraBatch.id);
        setState(() => _createdBatch = cameraBatch);
      }
    }
  }

  String _cellString(List<xl.Data?> row, int index) {
    if (index >= row.length) return '';
    final value = row[index]?.value;
    return value?.toString().trim() ?? '';
  }

  int? _extractNumber(String value) {
    final normalized = value
        .toLowerCase()
        .replaceAll('kbps', '')
        .replaceAll('gb', '')
        .replaceAll('tb', '')
        .replaceAll(',', '')
        .trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized)?.round();
  }

  double? _extractDecimal(String value) {
    final normalized = value.replaceAll(',', '.').trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  Future<void> _analyzeWithAssistant({
    String? sourceFilename,
    String? sourceType,
    List<String>? sheetNames,
    List<String>? headers,
    List<Map<String, dynamic>>? sampleData,
  }) async {
    final provider = context.read<InventoryProvider>();
    final analysis = await provider.analyzeImportAssistant(
      sourceFilename: sourceFilename,
      sourceType: sourceType,
      sheetNames: sheetNames,
      headers: headers,
      sampleData: sampleData,
    );
    if (!mounted) return;
    setState(() {
      _assistantAnalysis = analysis;
    });
  }
}
