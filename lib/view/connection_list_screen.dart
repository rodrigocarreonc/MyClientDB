import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/connection_card.dart';
import 'package:myclientdb/view/connection_screen.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

class ConnectionListScreen extends StatefulWidget {
  const ConnectionListScreen({super.key});

  @override
  State<ConnectionListScreen> createState() => _ConnectionListScreenState();
}

class _ConnectionListScreenState extends State<ConnectionListScreen> {
  String? _expandedId;

  void _openForm(BuildContext context, [DbConnection? connection]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ConnectionScreen(connection: connection),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DbConnection connection,
  ) async {
    final viewModel = context.read<ConnectionListViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar conexión'),
        content: Text('¿Eliminar "${connection.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await viewModel.delete(connection.id);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo eliminar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ConnectionListViewModel>();
    final count = viewModel.connections.length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 88,
        titleSpacing: 20,
        centerTitle: false,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Conexiones',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            if (!viewModel.isLoading && viewModel.errorMessage == null)
              Text(
                count == 1 ? '1 servidor guardado' : '$count servidores guardados',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        tooltip: 'Nueva conexión',
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add, size: 28),
      ),
      body: _buildList(context, viewModel),
    );
  }

  Widget _buildList(BuildContext context, ConnectionListViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.connections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            viewModel.errorMessage ?? 'No hay conexiones guardadas',
          ),
        ),
      );
    }
    return ListView(
      // Bottom space keeps the last card clear of the floating button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        for (final connection in viewModel.connections)
          ConnectionCard(
            key: ValueKey(connection.id),
            connection: connection,
            tester: viewModel.testerFor(connection.id),
            expanded: _expandedId == connection.id,
            onToggle: () => setState(
              () => _expandedId = _expandedId == connection.id ? null : connection.id,
            ),
            onEdit: () => _openForm(context, connection),
            onTest: () => viewModel.testerFor(connection.id).connect(connection),
            onDelete: () => _confirmDelete(context, connection),
          ),
      ],
    );
  }
}
