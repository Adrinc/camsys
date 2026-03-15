import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../../../../core/di/injection_container.dart';
import '../providers/tickets_provider.dart';
import '../widgets/ticket_card.dart';
import '../widgets/ticket_stats_card.dart';
import '../widgets/ticket_filters.dart';
import '../widgets/create_ticket_dialog.dart';
import 'ticket_detail_page.dart';

/// Página principal de tickets de soporte
class TicketsPage extends StatefulWidget {
  const TicketsPage({super.key});

  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TicketsProvider>().refreshAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<TicketsProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: () => provider.refreshAll(),
            child: CustomScrollView(
              slivers: [
                // Header con título
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        const Icon(Icons.support_agent, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mesa de Soporte',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              Text(
                                'Gestión de tickets correctivos y preventivos',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Colors.grey,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _navigateToCreateTicket(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Nuevo Ticket'),
                        ),
                      ],
                    ),
                  ),
                ),

                // Estadísticas
                if (provider.stats != null)
                  SliverToBoxAdapter(
                    child: TicketStatsCard(stats: provider.stats!),
                  ),

                // Filtros
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: TicketFilters(),
                  ),
                ),

                // Loading indicator
                if (provider.isLoading)
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),

                // Error message
                if (provider.error != null && !provider.isLoading)
                  SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            const SizedBox(height: 16),
                            Text(
                              'Error al cargar tickets',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              provider.error!,
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => provider.loadTickets(),
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Empty state
                if (provider.tickets.isEmpty &&
                    !provider.isLoading &&
                    provider.error == null)
                  SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(64),
                        child: Column(
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              size: 80,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'No hay tickets',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Crea un nuevo ticket para comenzar',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Colors.grey[500],
                                  ),
                            ),
                            const SizedBox(height: 24),
                            FilledButton.icon(
                              onPressed: () => _navigateToCreateTicket(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Crear Ticket'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Lista de tickets
                if (provider.tickets.isNotEmpty && !provider.isLoading)
                  SliverPadding(
                    padding: const EdgeInsets.all(24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final ticket = provider.tickets[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: TicketCard(
                              ticket: ticket,
                              onTap: () =>
                                  _navigateToDetail(context, ticket.id),
                            ),
                          );
                        },
                        childCount: provider.tickets.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _navigateToCreateTicket(BuildContext context) async {
    final provider = context.read<TicketsProvider>();
    final created = await CreateTicketDialog.show(context);
    if (created == true && mounted) {
      // Refrescar la lista de tickets
      provider.loadTickets();
    }
  }

  void _navigateToDetail(BuildContext context, String ticketId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => TicketsProvider(getIt<Dio>()),
          child: TicketDetailPage(ticketId: ticketId),
        ),
      ),
    );
  }
}
