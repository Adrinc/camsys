/// Estado de importación
enum ImportStatus {
  pending,
  processing,
  completed,
  completedWithErrors,
  failed,
  cancelled,
}

extension ImportStatusExtension on ImportStatus {
  String get value {
    switch (this) {
      case ImportStatus.pending:
        return 'pending';
      case ImportStatus.processing:
        return 'processing';
      case ImportStatus.completed:
        return 'completed';
      case ImportStatus.completedWithErrors:
        return 'completed_with_errors';
      case ImportStatus.failed:
        return 'failed';
      case ImportStatus.cancelled:
        return 'cancelled';
    }
  }

  String get displayName {
    switch (this) {
      case ImportStatus.pending:
        return 'Pendiente';
      case ImportStatus.processing:
        return 'Procesando';
      case ImportStatus.completed:
        return 'Completado';
      case ImportStatus.completedWithErrors:
        return 'Completado con errores';
      case ImportStatus.failed:
        return 'Fallido';
      case ImportStatus.cancelled:
        return 'Cancelado';
    }
  }

  String get color {
    switch (this) {
      case ImportStatus.pending:
        return 'grey';
      case ImportStatus.processing:
        return 'blue';
      case ImportStatus.completed:
        return 'green';
      case ImportStatus.completedWithErrors:
        return 'orange';
      case ImportStatus.failed:
        return 'red';
      case ImportStatus.cancelled:
        return 'grey';
    }
  }

  static ImportStatus fromString(String? value) {
    switch (value) {
      case 'pending':
        return ImportStatus.pending;
      case 'processing':
        return ImportStatus.processing;
      case 'completed':
        return ImportStatus.completed;
      case 'completed_with_errors':
        return ImportStatus.completedWithErrors;
      case 'failed':
        return ImportStatus.failed;
      case 'cancelled':
        return ImportStatus.cancelled;
      default:
        return ImportStatus.pending;
    }
  }
}

/// Tipo de fuente de importación
enum ImportSourceType {
  excel,
  csv,
  ocrImage,
  api,
  manual,
}

extension ImportSourceTypeExtension on ImportSourceType {
  String get value {
    switch (this) {
      case ImportSourceType.excel:
        return 'excel';
      case ImportSourceType.csv:
        return 'csv';
      case ImportSourceType.ocrImage:
        return 'ocr_image';
      case ImportSourceType.api:
        return 'api';
      case ImportSourceType.manual:
        return 'manual';
    }
  }

  String get displayName {
    switch (this) {
      case ImportSourceType.excel:
        return 'Excel';
      case ImportSourceType.csv:
        return 'CSV';
      case ImportSourceType.ocrImage:
        return 'Imagen (OCR)';
      case ImportSourceType.api:
        return 'API';
      case ImportSourceType.manual:
        return 'Manual';
    }
  }

  String get icon {
    switch (this) {
      case ImportSourceType.excel:
        return 'table_chart';
      case ImportSourceType.csv:
        return 'description';
      case ImportSourceType.ocrImage:
        return 'image_search';
      case ImportSourceType.api:
        return 'api';
      case ImportSourceType.manual:
        return 'edit';
    }
  }

  static ImportSourceType fromString(String? value) {
    switch (value) {
      case 'excel':
        return ImportSourceType.excel;
      case 'csv':
        return ImportSourceType.csv;
      case 'ocr_image':
        return ImportSourceType.ocrImage;
      case 'api':
        return ImportSourceType.api;
      case 'manual':
        return ImportSourceType.manual;
      default:
        return ImportSourceType.manual;
    }
  }
}

/// Modelo para lotes de importación
class ImportBatchModel {
  final String id;
  final String tenantId;
  final String batchName;
  final ImportSourceType sourceType;
  final String? sourceFilename;
  final String targetTable;
  final Map<String, String> columnMapping;
  final int totalRows;
  final int processedRows;
  final int successRows;
  final int errorRows;
  final int skippedRows;
  final ImportStatus status;
  final String? errorMessage;
  final String? sourceFileId;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime createdAt;
  final String? createdById;
  final String? createdByName;

  ImportBatchModel({
    required this.id,
    required this.tenantId,
    required this.batchName,
    required this.sourceType,
    this.sourceFilename,
    required this.targetTable,
    required this.columnMapping,
    this.totalRows = 0,
    this.processedRows = 0,
    this.successRows = 0,
    this.errorRows = 0,
    this.skippedRows = 0,
    this.status = ImportStatus.pending,
    this.errorMessage,
    this.sourceFileId,
    this.startedAt,
    this.completedAt,
    required this.createdAt,
    this.createdById,
    this.createdByName,
  });

  factory ImportBatchModel.fromJson(Map<String, dynamic> json) {
    Map<String, String> mapping = {};
    if (json['column_mapping'] != null) {
      if (json['column_mapping'] is Map) {
        mapping = Map<String, String>.from(json['column_mapping']);
      }
    }

    return ImportBatchModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      batchName: json['batch_name'] ?? '',
      sourceType: ImportSourceTypeExtension.fromString(json['source_type']),
      sourceFilename: json['source_filename'],
      targetTable: json['target_table'] ?? '',
      columnMapping: mapping,
      totalRows: json['total_rows'] ?? 0,
      processedRows: json['processed_rows'] ?? 0,
      successRows: json['success_rows'] ?? 0,
      errorRows: json['error_rows'] ?? 0,
      skippedRows: json['skipped_rows'] ?? 0,
      status: ImportStatusExtension.fromString(json['status']),
      errorMessage: json['error_message'],
      sourceFileId: json['source_file_id'],
      startedAt: json['started_at'] != null 
          ? DateTime.tryParse(json['started_at']) 
          : null,
      completedAt: json['completed_at'] != null 
          ? DateTime.tryParse(json['completed_at']) 
          : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      createdById: json['created_by'],
      createdByName: json['created_by_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenant_id': tenantId,
      'batch_name': batchName,
      'source_type': sourceType.value,
      'source_filename': sourceFilename,
      'target_table': targetTable,
      'column_mapping': columnMapping,
      'total_rows': totalRows,
      'processed_rows': processedRows,
      'success_rows': successRows,
      'error_rows': errorRows,
      'skipped_rows': skippedRows,
      'status': status.value,
      'error_message': errorMessage,
      'source_file_id': sourceFileId,
    };
  }

  /// Porcentaje de progreso
  double get progressPercentage {
    if (totalRows == 0) return 0;
    return processedRows / totalRows * 100;
  }

  /// Porcentaje de éxito
  double get successPercentage {
    if (processedRows == 0) return 0;
    return successRows / processedRows * 100;
  }

  /// Filas pendientes
  int get pendingRows => totalRows - processedRows;

  /// Si se puede cancelar
  bool get canCancel => status == ImportStatus.pending;

  /// Si se puede procesar
  bool get canProcess => status == ImportStatus.pending;

  /// Nombre legible de la tabla destino
  String get targetTableDisplayName {
    switch (targetTable) {
      case 'nvr_servers':
        return 'Servidores NVR';
      case 'cameras':
        return 'Cámaras';
      default:
        return targetTable;
    }
  }

  /// Duración del procesamiento
  Duration? get processingDuration {
    if (startedAt == null) return null;
    final end = completedAt ?? DateTime.now();
    return end.difference(startedAt!);
  }

  ImportBatchModel copyWith({
    String? id,
    String? tenantId,
    String? batchName,
    ImportSourceType? sourceType,
    String? sourceFilename,
    String? targetTable,
    Map<String, String>? columnMapping,
    int? totalRows,
    int? processedRows,
    int? successRows,
    int? errorRows,
    int? skippedRows,
    ImportStatus? status,
    String? errorMessage,
    String? sourceFileId,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? createdAt,
    String? createdById,
    String? createdByName,
  }) {
    return ImportBatchModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      batchName: batchName ?? this.batchName,
      sourceType: sourceType ?? this.sourceType,
      sourceFilename: sourceFilename ?? this.sourceFilename,
      targetTable: targetTable ?? this.targetTable,
      columnMapping: columnMapping ?? this.columnMapping,
      totalRows: totalRows ?? this.totalRows,
      processedRows: processedRows ?? this.processedRows,
      successRows: successRows ?? this.successRows,
      errorRows: errorRows ?? this.errorRows,
      skippedRows: skippedRows ?? this.skippedRows,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      sourceFileId: sourceFileId ?? this.sourceFileId,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      createdById: createdById ?? this.createdById,
      createdByName: createdByName ?? this.createdByName,
    );
  }
}

/// Modelo para items individuales de un lote de importación
class ImportBatchItemModel {
  final String id;
  final String tenantId;
  final String batchId;
  final int rowNumber;
  final Map<String, dynamic> rawData;
  final String status;
  final String? errorMessage;
  final String? createdRecordId;
  final String? createdRecordTable;
  final DateTime? processedAt;
  final DateTime createdAt;

  ImportBatchItemModel({
    required this.id,
    required this.tenantId,
    required this.batchId,
    required this.rowNumber,
    required this.rawData,
    this.status = 'pending',
    this.errorMessage,
    this.createdRecordId,
    this.createdRecordTable,
    this.processedAt,
    required this.createdAt,
  });

  factory ImportBatchItemModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = {};
    if (json['raw_data'] != null) {
      if (json['raw_data'] is Map) {
        data = Map<String, dynamic>.from(json['raw_data']);
      }
    }

    return ImportBatchItemModel(
      id: json['id'] ?? '',
      tenantId: json['tenant_id'] ?? '',
      batchId: json['batch_id'] ?? '',
      rowNumber: json['row_number'] ?? 0,
      rawData: data,
      status: json['status'] ?? 'pending',
      errorMessage: json['error_message'],
      createdRecordId: json['created_record_id'],
      createdRecordTable: json['created_record_table'],
      processedAt: json['processed_at'] != null 
          ? DateTime.tryParse(json['processed_at']) 
          : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  bool get isSuccess => status == 'success';
  bool get isError => status == 'error';
  bool get isPending => status == 'pending';
  bool get isSkipped => status == 'skipped';

  String get statusDisplayName {
    switch (status) {
      case 'pending':
        return 'Pendiente';
      case 'success':
        return 'Exitoso';
      case 'error':
        return 'Error';
      case 'skipped':
        return 'Omitido';
      default:
        return status;
    }
  }

  String get statusColor {
    switch (status) {
      case 'pending':
        return 'grey';
      case 'success':
        return 'green';
      case 'error':
        return 'red';
      case 'skipped':
        return 'orange';
      default:
        return 'grey';
    }
  }
}

/// Estadísticas de importación
class ImportStatsModel {
  final int totalBatches;
  final int pending;
  final int processing;
  final int completed;
  final int completedWithErrors;
  final int failed;
  final int totalRowsImported;
  final int totalSuccessRows;

  ImportStatsModel({
    this.totalBatches = 0,
    this.pending = 0,
    this.processing = 0,
    this.completed = 0,
    this.completedWithErrors = 0,
    this.failed = 0,
    this.totalRowsImported = 0,
    this.totalSuccessRows = 0,
  });

  factory ImportStatsModel.fromJson(Map<String, dynamic> json) {
    return ImportStatsModel(
      totalBatches: json['total_batches'] ?? 0,
      pending: json['pending'] ?? 0,
      processing: json['processing'] ?? 0,
      completed: json['completed'] ?? 0,
      completedWithErrors: json['completed_with_errors'] ?? 0,
      failed: json['failed'] ?? 0,
      totalRowsImported: json['total_rows_imported'] ?? 0,
      totalSuccessRows: json['total_success_rows'] ?? 0,
    );
  }

  double get successRate {
    if (totalRowsImported == 0) return 0;
    return totalSuccessRows / totalRowsImported * 100;
  }
}

/// Resultado de validación de importación
class ImportValidationResult {
  final bool isValid;
  final List<ImportValidationError> errors;
  final List<ImportValidationWarning> warnings;

  ImportValidationResult({
    required this.isValid,
    this.errors = const [],
    this.warnings = const [],
  });

  factory ImportValidationResult.fromJson(Map<String, dynamic> json) {
    List<ImportValidationError> errors = [];
    if (json['errors'] != null) {
      errors = (json['errors'] as List)
          .map((e) => ImportValidationError.fromJson(e))
          .toList();
    }

    List<ImportValidationWarning> warnings = [];
    if (json['warnings'] != null) {
      warnings = (json['warnings'] as List)
          .map((e) => ImportValidationWarning.fromJson(e))
          .toList();
    }

    return ImportValidationResult(
      isValid: json['valid'] ?? false,
      errors: errors,
      warnings: warnings,
    );
  }
}

class ImportValidationError {
  final String type;
  final String? column;
  final int? row;
  final String message;

  ImportValidationError({
    required this.type,
    this.column,
    this.row,
    required this.message,
  });

  factory ImportValidationError.fromJson(Map<String, dynamic> json) {
    return ImportValidationError(
      type: json['type'] ?? '',
      column: json['column'],
      row: json['row'],
      message: json['message'] ?? '',
    );
  }
}

class ImportValidationWarning {
  final String type;
  final String? column;
  final int? row;
  final String message;

  ImportValidationWarning({
    required this.type,
    this.column,
    this.row,
    required this.message,
  });

  factory ImportValidationWarning.fromJson(Map<String, dynamic> json) {
    return ImportValidationWarning(
      type: json['type'] ?? '',
      column: json['column'],
      row: json['row'],
      message: json['message'] ?? '',
    );
  }
}
