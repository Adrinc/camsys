import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';

/// Selector y previsualizador de imágenes reutilizable
class ImagePickerWidget extends StatelessWidget {
  final Uint8List? imageBytes;
  final String? existingImageUrl;
  final void Function(Uint8List bytes, String fileName) onImageSelected;
  final VoidCallback onImageRemoved;
  final double previewSize;
  final String selectButtonText;

  const ImagePickerWidget({
    super.key,
    this.imageBytes,
    this.existingImageUrl,
    required this.onImageSelected,
    required this.onImageRemoved,
    this.previewSize = 120,
    this.selectButtonText = 'Seleccionar imagen',
  });

  /// Construye URL absoluta cuando el backend retorna rutas relativas
  String? _buildFullImageUrl() {
    if (existingImageUrl == null || existingImageUrl!.isEmpty) return null;
    if (existingImageUrl!.startsWith('http://') ||
        existingImageUrl!.startsWith('https://')) {
      return existingImageUrl;
    }
    final fullUrl = '${AppConfig.serverUrl}${existingImageUrl!}';
    if (kDebugMode) {
      debugPrint('🖼️ [ImagePickerWidget] URL construida: $fullUrl');
    }
    return fullUrl;
  }

  Future<void> _pickImage(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        final bytes = result.files.single.bytes!;
        final fileName = result.files.single.name;
        onImageSelected(bytes, fileName);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al seleccionar imagen: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullImageUrl = _buildFullImageUrl();
    final hasImage = imageBytes != null || fullImageUrl != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasImage)
          Container(
            width: previewSize,
            height: previewSize,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageBytes != null
                  ? Image.memory(imageBytes!, fit: BoxFit.cover)
                  : fullImageUrl != null
                      ? Image.network(
                          fullImageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            final expected = loadingProgress.expectedTotalBytes;
                            final loaded =
                                loadingProgress.cumulativeBytesLoaded;
                            final progress =
                                expected != null ? loaded / expected : null;
                            return Center(
                              child: CircularProgressIndicator(value: progress),
                            );
                          },
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                        )
                      : const Icon(Icons.image),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: () => _pickImage(context),
              icon: const Icon(Icons.image),
              label: Text(selectButtonText),
            ),
            if (hasImage) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onImageRemoved,
                icon: const Icon(Icons.delete),
                label: const Text('Eliminar'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
