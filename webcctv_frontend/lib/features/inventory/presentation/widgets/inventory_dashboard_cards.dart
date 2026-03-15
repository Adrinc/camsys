import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// Tarjetas de resumen del dashboard de inventario
class InventoryDashboardCards extends StatelessWidget {
  final NvrServerStatsModel? nvrStats;
  final CameraStatsModel? cameraStats;
  final Map<String, dynamic>? executiveSummary;

  const InventoryDashboardCards({
    super.key,
    this.nvrStats,
    this.cameraStats,
    this.executiveSummary,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;
        final crossAxisCount = isWide ? 4 : 2;
        
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: isWide ? 1.5 : 1.2,
          children: [
            _buildStatCard(
              context,
              title: 'Servidores NVR',
              value: '${nvrStats?.totalServers ?? 0}',
              subtitle: '${nvrStats?.activeServers ?? 0} activos',
              icon: Icons.dns,
              color: Colors.blue,
            ),
            _buildStatCard(
              context,
              title: 'Cámaras',
              value: '${cameraStats?.totalCameras ?? 0}',
              subtitle: '${cameraStats?.activeCameras ?? 0} activas',
              icon: Icons.videocam,
              color: Colors.green,
            ),
            _buildStatCard(
              context,
              title: 'Almacenamiento',
              value: '${nvrStats?.totalStorageTb.toStringAsFixed(1) ?? 0} TB',
              subtitle: 'Capacidad total',
              icon: Icons.storage,
              color: Colors.orange,
            ),
            _buildStatCard(
              context,
              title: 'RAM Total',
              value: '${nvrStats?.totalRamGb ?? 0} GB',
              subtitle: 'En servidores',
              icon: Icons.memory,
              color: Colors.purple,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 28),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.trending_up, color: color, size: 16),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget para mostrar el estado de las licencias
class LicenseStatusWidget extends StatelessWidget {
  final int totalLicenses;
  final int usedLicenses;
  final int? expiringLicenses;

  const LicenseStatusWidget({
    super.key,
    required this.totalLicenses,
    required this.usedLicenses,
    this.expiringLicenses,
  });

  @override
  Widget build(BuildContext context) {
    final availableLicenses = totalLicenses - usedLicenses;
    final usagePercentage = totalLicenses > 0 
        ? (usedLicenses / totalLicenses * 100) 
        : 0.0;

    Color statusColor;
    if (usagePercentage > 90) {
      statusColor = Colors.red;
    } else if (usagePercentage > 75) {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.green;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Estado de Licencias',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (expiringLicenses != null && expiringLicenses! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.warning, size: 14, color: Colors.orange[800]),
                        const SizedBox(width: 4),
                        Text(
                          '$expiringLicenses por expirar',
                          style: TextStyle(
                            color: Colors.orange[800],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: usagePercentage / 100,
                backgroundColor: Colors.grey[200],
                color: statusColor,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLicenseInfo(
                  context,
                  label: 'Usadas',
                  value: usedLicenses,
                  color: statusColor,
                ),
                _buildLicenseInfo(
                  context,
                  label: 'Disponibles',
                  value: availableLicenses,
                  color: Colors.green,
                ),
                _buildLicenseInfo(
                  context,
                  label: 'Total',
                  value: totalLicenses,
                  color: Colors.blue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLicenseInfo(
    BuildContext context, {
    required String label,
    required int value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
