import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../data/models/dashboard_models.dart';
import '../../dashboard_service.dart';
import '../widgets/tenant_selector.dart';

/// Página principal del dashboard con estadísticas y gráficos
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _service = DashboardService();

  bool _isLoading = true;
  String? _error;
  String? _selectedTenantId; // null = usar el tenant del JWT
  bool _isSuperAdmin = false;

  DashboardSummary? _summary;
  TicketStats? _ticketStats;
  List<TicketTrend> _ticketTrend = [];
  InvoiceStats? _invoiceStats;
  List<TechnicianWorkload> _technicians = [];

  @override
  void initState() {
    super.initState();
    _checkSuperAdmin();
    _loadData();
  }

  void _checkSuperAdmin() {
    final authBloc = context.read<AuthBloc>();
    final state = authBloc.state;
    if (state is AuthAuthenticated) {
      final role = state.user.role?.toLowerCase() ?? '';
      _isSuperAdmin = role == 'super_admin' ||
          role == 'superadmin' ||
          role == 'super administrador' ||
          role == 'admin_global';
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _service.getDashboardSummary(tenantId: _selectedTenantId),
        _service.getTicketStats(tenantId: _selectedTenantId),
        _service.getTicketsTrend(days: 14, tenantId: _selectedTenantId),
        _service.getInvoiceStats(tenantId: _selectedTenantId),
        _service.getTechniciansWorkload(tenantId: _selectedTenantId),
      ]);

      if (mounted) {
        setState(() {
          _summary = results[0] as DashboardSummary;
          _ticketStats = results[1] as TicketStats;
          _ticketTrend = results[2] as List<TicketTrend>;
          _invoiceStats = results[3] as InvoiceStats;
          _technicians = results[4] as List<TechnicianWorkload>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error cargando datos: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _onTenantChanged(String? tenantId) {
    setState(() {
      _selectedTenantId = tenantId;
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: colorScheme.error),
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: colorScheme.error)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.dashboard, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dashboard',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Selector de tenant (solo para super_admin)
                if (_isSuperAdmin) ...[
                  SizedBox(
                    width: 250,
                    child: TenantSelector(
                      selectedTenantId: _selectedTenantId,
                      onTenantChanged: _onTenantChanged,
                      showAllOption: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadData,
                  tooltip: 'Actualizar',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // KPI Cards Grid
            _buildKPIGrid(colorScheme),
            const SizedBox(height: 24),

            // Charts Row
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  // Desktop: 2 columnas
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildTicketStatusChart(colorScheme)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTicketTrendChart(colorScheme)),
                    ],
                  );
                } else {
                  // Mobile: columna única
                  return Column(
                    children: [
                      _buildTicketStatusChart(colorScheme),
                      const SizedBox(height: 16),
                      _buildTicketTrendChart(colorScheme),
                    ],
                  );
                }
              },
            ),
            const SizedBox(height: 24),

            // Revenue and Technicians
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildRevenueCard(colorScheme)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTechniciansCard(colorScheme)),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildRevenueCard(colorScheme),
                      const SizedBox(height: 16),
                      _buildTechniciansCard(colorScheme),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKPIGrid(ColorScheme colorScheme) {
    if (_summary == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildKPICard(
          title: 'Tickets Abiertos',
          value: _summary!.openTickets.toString(),
          subtitle: '${_summary!.criticalTickets} críticos',
          icon: Icons.confirmation_number,
          color: Colors.orange,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Cumplimiento SLA',
          value: '${_summary!.slaCompliancePct.toStringAsFixed(1)}%',
          subtitle: 'Últimos 30 días',
          icon: Icons.speed,
          color: _summary!.slaCompliancePct >= 90 ? Colors.green : Colors.red,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Clientes Activos',
          value: _summary!.activeClients.toString(),
          subtitle: '${_summary!.activePolicies} pólizas',
          icon: Icons.business,
          color: Colors.blue,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Por Vencer',
          value: _summary!.policiesExpiringSoon.toString(),
          subtitle: 'Próximos 30 días',
          icon: Icons.event,
          color: Colors.amber,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Vencido',
          value: _formatCurrency(_summary!.overdueAmount),
          subtitle: 'Cartera vencida',
          icon: Icons.warning,
          color: Colors.red,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Ingresos del Mes',
          value: _formatCurrency(_summary!.currentMonthRevenue),
          subtitle: 'Facturación actual',
          icon: Icons.attach_money,
          color: Colors.green,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Usuarios Activos',
          value: _summary!.activeUsers.toString(),
          subtitle: '${_summary!.usersOnlineToday} hoy',
          icon: Icons.people,
          color: Colors.purple,
          colorScheme: colorScheme,
        ),
        _buildKPICard(
          title: 'Inventario',
          value: '${_summary!.activeCameras}',
          subtitle: '${_summary!.activeNvrs} NVRs',
          icon: Icons.videocam,
          color: Colors.teal,
          colorScheme: colorScheme,
        ),
      ],
    );
  }

  Widget _buildKPICard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required ColorScheme colorScheme,
  }) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketStatusChart(ColorScheme colorScheme) {
    if (_ticketStats == null) return const SizedBox.shrink();

    final stats = _ticketStats!;
    final sections = [
      _PieData('Abiertos', stats.openCount, Colors.blue),
      _PieData('Asignados', stats.assignedCount, Colors.orange),
      _PieData('En Progreso', stats.inProgressCount, Colors.amber),
      _PieData('Completados', stats.completedCount, Colors.green),
      _PieData('Cancelados', stats.cancelledCount, Colors.grey),
    ].where((s) => s.value > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.pie_chart, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tickets por Estado',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sections: sections
                            .map((s) => PieChartSectionData(
                                  value: s.value.toDouble(),
                                  title: s.value.toString(),
                                  color: s.color,
                                  radius: 60,
                                  titleStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ))
                            .toList(),
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: sections
                        .map((s) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: s.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${s.label}: ${s.value}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurface
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMiniStat(
                    'Preventivos', stats.preventiveCount, Colors.blue),
                _buildMiniStat(
                    'Correctivos', stats.correctiveCount, Colors.orange),
                _buildMiniStat('Emergencias', stats.emergencyCount, Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildTicketTrendChart(ColorScheme colorScheme) {
    if (_ticketTrend.isEmpty) return const SizedBox.shrink();

    final spots = _ticketTrend.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.total.toDouble());
    }).toList();

    final completedSpots = _ticketTrend.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.completed.toDouble());
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tendencia de Tickets (14 días)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 5,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: colorScheme.outline.withValues(alpha: 0.2),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        interval: 2,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx >= 0 && idx < _ticketTrend.length) {
                            final date = _ticketTrend[idx].date;
                            return Text(
                              DateFormat('dd').format(date),
                              style: TextStyle(
                                fontSize: 10,
                                color: colorScheme.onSurface
                                    .withValues(alpha: 0.5),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.blue.withValues(alpha: 0.1),
                      ),
                    ),
                    LineChartBarData(
                      spots: completedSpots,
                      isCurved: true,
                      color: Colors.green,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.green.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Total', Colors.blue),
                const SizedBox(width: 24),
                _buildLegendItem('Completados', Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildRevenueCard(ColorScheme colorScheme) {
    if (_invoiceStats == null) return const SizedBox.shrink();

    final stats = _invoiceStats!;
    final change = stats.monthOverMonthChange;
    final isPositive = change >= 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.payments, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Facturación',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Este Mes',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      Text(
                        _formatCurrency(stats.currentMonthTotal),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            isPositive
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 14,
                            color: isPositive ? Colors.green : Colors.red,
                          ),
                          Text(
                            '${change.abs().toStringAsFixed(1)}% vs mes anterior',
                            style: TextStyle(
                              fontSize: 12,
                              color: isPositive ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _buildRevenueRow(
                          'Pendiente', stats.pendingAmount, Colors.amber),
                      const SizedBox(height: 8),
                      _buildRevenueRow(
                          'Pagado', stats.paidAmount, Colors.green),
                      const SizedBox(height: 8),
                      _buildRevenueRow(
                          'Vencido', stats.overdueAmount, Colors.red),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueRow(String label, double amount, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
        const Spacer(),
        Text(
          _formatCurrency(amount),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildTechniciansCard(ColorScheme colorScheme) {
    if (_technicians.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.engineering, color: colorScheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Carga de Técnicos',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Center(
                child: Text('No hay técnicos con tickets asignados'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.engineering, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Carga de Técnicos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._technicians.take(5).map((tech) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            colorScheme.primary.withValues(alpha: 0.1),
                        child: Text(
                          tech.technicianName.isNotEmpty
                              ? tech.technicianName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tech.technicianName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            Text(
                              '${tech.activeTickets} activos · ${tech.completedTickets} completados',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurface
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (tech.avgRating > 0) ...[
                        const Icon(Icons.star, size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          tech.avgRating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    final format = NumberFormat.currency(
      locale: 'es_MX',
      symbol: '\$',
      decimalDigits: 0,
    );
    return format.format(amount);
  }
}

class _PieData {
  final String label;
  final int value;
  final Color color;

  _PieData(this.label, this.value, this.color);
}
