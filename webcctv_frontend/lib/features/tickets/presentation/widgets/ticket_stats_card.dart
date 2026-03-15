import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// Widget de estadísticas de tickets
class TicketStatsCard extends StatelessWidget {
  final TicketStatsModel stats;

  const TicketStatsCard({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildStatCard(
              context,
              'Total',
              stats.total.toString(),
              Icons.confirmation_number,
              Colors.blue,
            ),
            _buildStatCard(
              context,
              'Abiertos',
              stats.openCount.toString(),
              Icons.folder_open,
              Colors.cyan,
            ),
            _buildStatCard(
              context,
              'En Progreso',
              stats.inProgressCount.toString(),
              Icons.trending_up,
              Colors.orange,
            ),
            _buildStatCard(
              context,
              'Completados',
              stats.completedCount.toString(),
              Icons.check_circle,
              Colors.green,
            ),
            _buildStatCard(
              context,
              'Urgentes',
              stats.urgentCount.toString(),
              Icons.priority_high,
              Colors.red,
            ),
            _buildStatCard(
              context,
              'Preventivo',
              stats.preventiveCount.toString(),
              Icons.build,
              Colors.teal,
            ),
            _buildStatCard(
              context,
              'Correctivo',
              stats.correctiveCount.toString(),
              Icons.warning,
              Colors.deepOrange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const Spacer(),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
        ],
      ),
    );
  }
}
