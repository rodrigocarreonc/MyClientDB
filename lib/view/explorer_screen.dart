import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/shared_widgets.dart';
import 'package:myclientdb/view/sql_console.dart';
import 'package:myclientdb/view/sql_editor.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

/// Connects to [connection] to browse its tables and run queries.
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

  /// Without a database selected, the screen lists them all to pick one.
  late bool _pickingDatabase = _viewModel.database == null;
  int _tab = 0;
  final _sqlController = SqlController();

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
    _viewModel.addListener(_resetFilter);
    _viewModel.connect();
  }

  /// The filter for databases makes no sense for tables, and vice versa.
  void _resetFilter() {
    if (_pickingDatabase == (_viewModel.database == null)) return;
    _pickingDatabase = !_pickingDatabase;
    _query = '';
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _sqlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => PopScope(
      // From the console, back returns to the tables instead of losing the SQL.
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selectTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            _buildTablesTab(),
            SqlConsole(
              viewModel: _viewModel,
              controller: _sqlController,
              keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
            ),
          ],
        ),
        bottomNavigationBar: _buildNavigationBar(),
      ),
    ),
  );

  void _selectTab(int index) {
    FocusScope.of(context).unfocus();
    setState(() => _tab = index);
  }

  /// Shows the rows of [table] in the console.
  Future<void> _openTable(String table) async {
    final draft = _sqlController.text.trim();
    final sql = 'SELECT * FROM ${sqlName(table)};';
    _sqlController.replaceAll(sql);
    _selectTab(1);
    // What was written there can still be recovered from the history.
    if (draft.isNotEmpty) await _viewModel.remember(draft);
    if (mounted) await _viewModel.runQuery(sql);
  }

  Widget _buildTablesTab() => Scaffold(
    appBar: _buildAppBar(),
    body: Column(
      children: [
        _buildFilters(),
        const Divider(height: 1, color: AppColors.border),
        Expanded(child: _buildContent()),
      ],
    ),
  );

  AppBar _buildAppBar() => AppBar(
    toolbarHeight: 84,
    leadingWidth: 60,
    titleSpacing: 16,
    centerTitle: false,
    scrolledUnderElevation: 0,
    shape: const Border(bottom: BorderSide(color: AppColors.border)),
    flexibleSpace: EnvironmentStrip(widget.connection.environment),
    leading: Padding(
      padding: const EdgeInsets.only(left: 20),
      child: Center(
        child: OutlinedIconButton(
          tooltip: 'Volver',
          icon: Icons.arrow_back,
          onPressed: () => Navigator.pop(context),
        ),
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
        // The list below already serves to pick the first one.
        if (!_pickingDatabase) ...[
          const Text(
            'Base de datos',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          _buildDatabasePicker(),
          const SizedBox(height: 12),
        ],
        SearchField(
          key: ValueKey(_pickingDatabase),
          hint: _pickingDatabase
              ? 'Filtrar bases de datos...'
              : 'Filtrar tablas...',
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
        // Shown until the list of databases arrives.
        hint: Text(_viewModel.database!),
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

    final query = _query.trim().toLowerCase();
    final names = _pickingDatabase ? _viewModel.databases : _viewModel.tables;
    final visible = [
      for (final name in names)
        if (name.toLowerCase().contains(query)) name,
    ];
    return Column(
      children: [
        Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            '${_pickingDatabase ? 'BASES DE DATOS' : 'TABLAS'} (${visible.length})',
            style: _headingStyle,
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    query.isNotEmpty
                        ? 'Sin resultados'
                        : _pickingDatabase
                        ? 'No hay bases de datos'
                        : 'No hay tablas',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  itemCount: visible.length,
                  itemBuilder: (context, i) => _buildItem(visible[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildItem(String name) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 1,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      onTap: () => _pickingDatabase
          ? _viewModel.selectDatabase(name)
          : _openTable(name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(
              _pickingDatabase ? Icons.storage : Icons.table_chart_outlined,
              size: 24,
              color: AppColors.blue,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: _codeStyle.copyWith(fontSize: 16),
              ),
            ),
            const Icon(Icons.chevron_right, size: 24, color: AppColors.muted),
          ],
        ),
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
      selectedIndex: _tab,
      onDestinationSelected: _selectTab,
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
          icon: Icon(Icons.storage, color: AppColors.muted),
          selectedIcon: Icon(Icons.storage, color: AppColors.blue),
          label: 'Explorar',
        ),
        NavigationDestination(
          icon: Icon(Icons.terminal, color: AppColors.muted),
          selectedIcon: Icon(Icons.terminal, color: AppColors.blue),
          label: 'Consola SQL',
        ),
      ],
    ),
  );
}
