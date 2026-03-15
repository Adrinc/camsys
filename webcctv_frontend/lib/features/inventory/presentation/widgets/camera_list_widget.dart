import 'package:flutter/material.dart';
import '../../data/models/camera_model.dart';

/// Widget de lista de cámaras
class CameraListWidget extends StatefulWidget {
  final List<CameraModel> cameras;
  final Function(CameraModel) onCameraTap;
  final VoidCallback onAddCamera;
  final Future<List<CameraModel>> Function(String) onSearch;
  final bool isLoading;

  const CameraListWidget({
    super.key,
    required this.cameras,
    required this.onCameraTap,
    required this.onAddCamera,
    required this.onSearch,
    this.isLoading = false,
  });

  @override
  State<CameraListWidget> createState() => _CameraListWidgetState();
}

class _CameraListWidgetState extends State<CameraListWidget> {
  final TextEditingController _searchController = TextEditingController();
  List<CameraModel>? _searchResults;
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CameraModel> get _displayCameras => _searchResults ?? widget.cameras;

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = null;
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    
    try {
      final results = await widget.onSearch(query);
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      setState(() => _isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.cameras.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Barra de búsqueda y acciones
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar cámaras...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _performSearch('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onChanged: (value) {
                    if (value.length >= 2 || value.isEmpty) {
                      _performSearch(value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: widget.onAddCamera,
                icon: const Icon(Icons.add),
                label: const Text('Agregar'),
              ),
            ],
          ),
        ),
        
        // Resultados de búsqueda o lista
        if (_isSearching)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_displayCameras.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _searchResults != null ? Icons.search_off : Icons.videocam_off,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchResults != null
                        ? 'No se encontraron cámaras'
                        : 'No hay cámaras registradas',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  if (_searchResults == null) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: widget.onAddCamera,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar cámara'),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _searchResults != null
                        ? '${_displayCameras.length} resultados'
                        : '${_displayCameras.length} cámaras',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _displayCameras.length,
                    itemBuilder: (context, index) {
                      final camera = _displayCameras[index];
                      return CameraListTile(
                        camera: camera,
                        onTap: () => widget.onCameraTap(camera),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Tile individual de cámara
class CameraListTile extends StatelessWidget {
  final CameraModel camera;
  final VoidCallback onTap;

  const CameraListTile({
    super.key,
    required this.camera,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: _buildCameraIcon(context),
        title: Row(
          children: [
            Expanded(
              child: Text(
                camera.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _getCameraTypeColor(camera.cameraType).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                camera.cameraType.displayName,
                style: TextStyle(
                  fontSize: 10,
                  color: _getCameraTypeColor(camera.cameraType),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                if (camera.ipAddress != null) ...[
                  Icon(Icons.lan, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    camera.ipAddress!,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 12),
                ],
                if (camera.nvrName != null) ...[
                  Icon(Icons.dns, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      camera.nvrName!,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                if (camera.resolution != null)
                  _buildInfoChip(Icons.aspect_ratio, camera.resolution!),
                if (camera.ips != null) ...[
                  const SizedBox(width: 6),
                  _buildInfoChip(Icons.speed, '${camera.ips} IPS'),
                ],
                if (camera.area != null) ...[
                  const SizedBox(width: 6),
                  _buildInfoChip(Icons.location_on, camera.area!),
                ],
              ],
            ),
          ],
        ),
        trailing: _buildStatusBadge(context),
        isThreeLine: true,
      ),
    );
  }

  Widget _buildCameraIcon(BuildContext context) {
    IconData icon;
    
    switch (camera.cameraType) {
      case CameraType.ptz:
        icon = Icons.control_camera;
        break;
      case CameraType.dome:
      case CameraType.microDome:
      case CameraType.dome360:
        icon = Icons.videocam;
        break;
      case CameraType.bullet:
        icon = Icons.camera_outdoor;
        break;
      case CameraType.fisheye:
        icon = Icons.panorama_fish_eye;
        break;
      case CameraType.thermal:
        icon = Icons.thermostat;
        break;
      default:
        icon = Icons.videocam;
    }

    Color statusColor;
    switch (camera.status) {
      case 'active':
        statusColor = Colors.green;
        break;
      case 'inactive':
        statusColor = Colors.grey;
        break;
      case 'faulty':
        statusColor = Colors.red;
        break;
      case 'under_maintenance':
        statusColor = Colors.orange;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: statusColor),
    );
  }

  Widget _buildStatusBadge(BuildContext context) {
    Color color;
    String label;
    
    switch (camera.status) {
      case 'active':
        color = Colors.green;
        label = 'Activa';
        break;
      case 'inactive':
        color = Colors.grey;
        label = 'Inactiva';
        break;
      case 'faulty':
        color = Colors.red;
        label = 'Falla';
        break;
      case 'under_maintenance':
        color = Colors.orange;
        label = 'Mant.';
        break;
      default:
        color = Colors.grey;
        label = camera.status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey[700]),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  Color _getCameraTypeColor(CameraType type) {
    switch (type) {
      case CameraType.ptz:
        return Colors.purple;
      case CameraType.dome:
      case CameraType.microDome:
        return Colors.blue;
      case CameraType.dome360:
        return Colors.indigo;
      case CameraType.bullet:
        return Colors.teal;
      case CameraType.fisheye:
        return Colors.cyan;
      case CameraType.thermal:
        return Colors.deepOrange;
      case CameraType.encoder:
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }
}
