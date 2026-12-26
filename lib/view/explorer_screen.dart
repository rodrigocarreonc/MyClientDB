import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/model/db_table.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/approx_rows.dart';
import 'package:myclientdb/view/shared_widgets.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

/// Connects to [connection] and lists the tables of its databases.
class ExplorerScreen extends StatefulWidget {
  final DbConnection connection;
  const ExplorerScreen({super.key, required this.connection});

  @override
  State<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends State<ExplorerScreen> {
  late final _viewModel = context.read<ConnectionListViewModel>().newExplorer(
    widget.connection,
  );
  String _query = '';

  static const _codeStyle = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Menlo'],
    fontSize: 15,
    color: AppColors.text,
  );
  static const _headingStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    color: AppColors.muted,
  );

  @override
  void initState() {
    super.initState();
    _viewModel.connect();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildFilters(),
          const Divider(height: 1, color: AppColors.border),
          Expanded(child: _buildContent()),
        ],
      ),
      bottomNavigationBar: _buildNavigationBar(),
    ),
  );

  AppBar _buildAppBar() => AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 84,
    titleSpacing: 20,
    centerTitle: false,
    scrolledUnderElevation: 0,
    shape: const Border(bottom: BorderSide(color: AppColors.border)),
    flexibleSpace: Align(
      alignment: Alignment.topCenter,
      child: Semantics(
        label: widget.connection.environment.label,
        child: Container(height: 5, color: widget.connection.environment.color),
      ),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.connection.label,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        _buildStatus(),
      ],
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 20),
        child: OutlinedIconButton(
          tooltip: 'Desconectar',
          icon: Icons.logout,
          onPressed: () => Navigator.pop(context),
        ),
      ),
    ],
  );

  Widget _buildStatus() {
    final (color, text) = _viewModel.latencyMs != null
        ? (AppColors.green, '${_viewModel.latencyMs} ms')
        : _viewModel.errorMessage != null
        ? (AppColors.red, 'Sin conexión')
        : (AppColors.muted, 'Conectando...');
    return Row(
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 5),
        Text(text, style: _codeStyle.copyWith(fontSize: 13, color: color)),
      ],
    );
  }

  Widget _buildFilters() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Base de datos',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 6),
        _buildDatabasePicker(),
        const SizedBox(height: 12),
        SearchField(
          hint: 'Filtrar tablas...',
          onChanged: (v) => setState(() => _query = v),
        ),
      ],
    ),
  );

  Widget _buildDatabasePicker() => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: AppColors.border),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        borderRadius: BorderRadius.circular(8),
        icon: const Icon(Icons.expand_more, size: 20, color: AppColors.muted),
        style: _codeStyle,
        hint: const Text('Selecciona una base de datos'),
        value: _viewModel.database,
        items: [
          for (final name in _viewModel.databases)
            DropdownMenuItem(
              value: name,
              child: Text(name, overflow: TextOverflow.ellipsis),
            ),
        ],
        // One query at a time, and none on a broken connection.
        onChanged: _viewModel.isLoading || _viewModel.errorMessage != null
            ? null
            : (name) => _viewModel.selectDatabase(name!),
      ),
    ),
  );

  Widget _buildContent() {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                _viewModel.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.red),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _viewModel.connect,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_viewModel.database == null) {
      return const Center(child: Text('Elige una base de datos para ver sus tablas'));
    }

    final query = _query.trim().toLowerCase();
    final visible = [
      for (final table in _viewModel.tables)
        if (table.name.toLowerCase().contains(query)) table,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('TABLAS (${visible.length})', style: _headingStyle),
              const Text('FILAS APROX.', style: _headingStyle),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(query.isEmpty ? 'No hay tablas' : 'Sin resultados'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  itemCount: visible.length,
                  itemBuilder: (context, i) => _buildTable(visible[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildTable(DbTable table) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 1,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.table_chart_outlined, size: 20, color: AppColors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  table.name,
                  overflow: TextOverflow.ellipsis,
                  style: _codeStyle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            table.approxRows == null ? 'Vista' : approxRows(table.approxRows!),
            style: _codeStyle.copyWith(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );

  Widget _buildNavigationBar() => DecoratedBox(
    // The bar's own background would cover the line otherwise.
    position: DecorationPosition.foreground,
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: NavigationBar(
      height: 68,
      backgroundColor: AppColors.background,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.muted,
        ),
      ),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.storage, color: AppColors.blue),
          label: 'Explorar',
        ),
        NavigationDestination(
          enabled: false,
          tooltip: 'Consola SQL (próximamente)',
          icon: Icon(Icons.terminal, color: AppColors.muted),
          label: 'Consola SQL',
        ),
      ],
    ),
  );
}
