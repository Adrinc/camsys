import 'package:flutter/material.dart';
import '../../data/models/nvr_server_model.dart';

/// Widget de lista de servidores NVR
class NvrListWidget extends StatelessWidget {
  final List<NvrServerModel> nvrServers;
  final Function(NvrServerModel) onNvrTap;
  final VoidCallback onAddNvr;
  final bool isLoading;

  const NvrListWidget({
    super.key,
    required this.nvrServers,
    required this.onNvrTap,
    required this.onAddNvr,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && nvrServers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (nvrServers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.dns_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No hay servidores NVR registrados',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onAddNvr,
              icon: const Icon(Icons.add),
              label: const Text('Agregar NVR'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${nvrServers.length} servidores',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              ElevatedButton.icon(
                onPressed: onAddNvr,
                icon: const Icon(Icons.add),
                label: const Text('Agregar NVR'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: nvrServers.length,
            itemBuilder: (context, index) {
              final nvr = nvrServers[index];
              return NvrListTile(
                nvr: nvr,
                onTap: () => onNvrTap(nvr),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Tile individual de servidor NVR
class NvrListTile extends StatelessWidget {
  final NvrServerModel nvr;
  final VoidCallback onTap;

  const NvrListTile({
    super.key,
    required this.nvr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: _buildStatusIndicator(context),
        title: Row(
          children: [
            Expanded(
              child: Text(
                nvr.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (nvr.edition != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _getEditionColor(nvr.edition!).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  nvr.edition!,
                  style: TextStyle(
                    fontSize: 11,
                    color: _getEditionColor(nvr.edition!),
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
                if (nvr.ipAddress != null) ...[
                  Icon(Icons.lan, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    nvr.ipAddress!,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 12),
                ],
                if (nvr.model != null) ...[
                  Icon(Icons.computer, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      nvr.model!,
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
                _buildInfoChip(
                  Icons.videocam,
                  '${nvr.cameraCount ?? nvr.cameraChannels} cámaras',
                ),
                const SizedBox(width: 8),
                if (nvr.ramGb != null)
                  _buildInfoChip(Icons.memory, '${nvr.ramGb} GB'),
                const SizedBox(width: 8),
                if (nvr.totalStorageTb != null)
                  _buildInfoChip(Icons.storage, '${nvr.totalStorageTb} TB'),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (nvr.vmsVersion != null)
              Text(
                'v${nvr.vmsVersion}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            const SizedBox(height: 4),
            if (nvr.brandName != null)
              Text(
                nvr.brandName!,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _buildStatusIndicator(BuildContext context) {
    Color color;
    IconData icon;
    
    switch (nvr.status) {
      case 'active':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'inactive':
        color = Colors.grey;
        icon = Icons.cancel;
        break;
      case 'faulty':
        color = Colors.red;
        icon = Icons.error;
        break;
      case 'under_maintenance':
        color = Colors.orange;
        icon = Icons.build;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color),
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

  Color _getEditionColor(String edition) {
    switch (edition.toLowerCase()) {
      case 'enterprise':
        return Colors.purple;
      case 'professional':
        return Colors.blue;
      case 'standard':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
