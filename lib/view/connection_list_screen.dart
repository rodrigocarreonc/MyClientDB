import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/connection_card.dart';
import 'package:myclientdb/view/connection_screen.dart';
import 'package:myclientdb/view/explorer_screen.dart';
import 'package:myclientdb/view/shared_widgets.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

class ConnectionListScreen extends StatefulWidget {
  const ConnectionListScreen({super.key});

  @override
  State<ConnectionListScreen> createState() => _ConnectionListScreenState();
}

class _ConnectionListScreenState extends State<ConnectionListScreen> {
  bool _showSearch = false;
  String _query = '';
  String? _expandedId;

  AppColors get _colors => AppColors.of(context);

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

  void _toggleSearch() => setState(() {
    _showSearch = !_showSearch;
    // A hidden filter would make connections look lost.
    _query = '';
  });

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
        shape: Border(bottom: BorderSide(color: _colors.border)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Conexiones',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _colors.text,
              ),
            ),
            if (!viewModel.isLoading && viewModel.errorMessage == null)
              Text(
                count == 1 ? '1 servidor guardado' : '$count servidores guardados',
                style: TextStyle(fontSize: 14, color: _colors.muted),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: OutlinedIconButton(
              tooltip: _showSearch ? 'Ocultar búsqueda' : 'Buscar',
              icon: Icons.search,
              onPressed: _toggleSearch,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        tooltip: 'Nueva conexión',
        backgroundColor: _colors.blue,
        foregroundColor: _colors.onAccent,
        child: const Icon(Icons.add, size: 28),
      ),
      body: Column(
        children: [
          if (_showSearch) _buildSearch(),
          Expanded(child: _buildList(context, viewModel)),
        ],
      ),
    );
  }

  Widget _buildSearch() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    child: SearchField(
      hint: 'Buscar alias o host...',
      autofocus: true,
      onChanged: (v) => setState(() => _query = v),
    ),
  );

  Widget _buildList(BuildContext context, ConnectionListViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final query = _query.trim().toLowerCase();
    final visible = viewModel.connections.where(
      (c) =>
          c.label.toLowerCase().contains(query) ||
          c.host.toLowerCase().contains(query),
    );
    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            viewModel.errorMessage ??
                (query.isEmpty ? 'No hay conexiones guardadas' : 'Sin resultados'),
          ),
        ),
      );
    }
    return ListView(
      // Bottom space keeps the last card clear of the floating button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        for (final connection in visible)
          ConnectionCard(
            key: ValueKey(connection.id),
            connection: connection,
            tester: viewModel.testerFor(connection.id),
            expanded: _expandedId == connection.id,
            onOpen: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExplorerScreen(connection: connection),
              ),
            ),
            onToggle: () => setState(
              () => _expandedId = _expandedId == connection.id ? null : connection.id,
            ),
            onEdit: () => _openForm(context, connection),
            onTest: () => viewModel.test(connection),
            onDelete: () => _confirmDelete(context, connection),
          ),
      ],
    );
  }
}
