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
  bool _showSearch = false;
  String _query = '';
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: IconButton.outlined(
              tooltip: _showSearch ? 'Ocultar búsqueda' : 'Buscar',
              onPressed: _toggleSearch,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.muted,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.search, size: 22),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        tooltip: 'Nueva conexión',
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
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

  Widget _buildSearch() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: TextField(
        autofocus: true,
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: 'Buscar alias o host...',
          hintStyle: const TextStyle(color: AppColors.muted),
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.muted),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          border: border,
          enabledBorder: border,
        ),
      ),
    );
  }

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
