import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/connection_screen.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

class ConnectionListScreen extends StatelessWidget {
  const ConnectionListScreen({super.key});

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

    return Scaffold(
      appBar: AppBar(title: const Text('Conexiones')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        tooltip: 'Nueva conexión',
        child: const Icon(Icons.add),
      ),
      body: _buildBody(context, viewModel),
    );
  }

  Widget _buildBody(BuildContext context, ConnectionListViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.connections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(viewModel.errorMessage ?? 'No hay conexiones guardadas'),
        ),
      );
    }
    return ListView(
      // Keeps the last tile's buttons clear of the floating button.
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        for (final connection in viewModel.connections)
          _buildTile(context, viewModel, connection),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context,
    ConnectionListViewModel viewModel,
    DbConnection connection,
  ) {
    final tester = viewModel.testerFor(connection.id);
    return ListenableBuilder(
      key: ValueKey(connection.id),
      listenable: tester,
      builder: (context, _) => ListTile(
        title: Text(connection.label),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${connection.user}@${connection.host}:${connection.port}'),
            if (tester.isSuccess)
              const Text('¡Conexión Exitosa!', style: TextStyle(color: Colors.green)),
            if (tester.errorMessage != null)
              Text(tester.errorMessage!, style: const TextStyle(color: Colors.red)),
          ],
        ),
        onTap: () => _openForm(context, connection),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Probar conexión',
              onPressed: tester.isLoading ? null : () => tester.connect(connection),
              icon: tester.isLoading
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: () => _confirmDelete(context, connection),
              icon: const Icon(Icons.delete),
            ),
          ],
        ),
      ),
    );
  }
}
