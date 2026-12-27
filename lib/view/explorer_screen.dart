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

  AppColors get _colors => AppColors.of(context);

  TextStyle get _codeStyle => TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Menlo'],
    fontSize: 15,
    color: _colors.text,
  );
  TextStyle get _headingStyle => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    color: _colors.muted,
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
        Divider(height: 1, color: _colors.border),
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
    shape: Border(bottom: BorderSide(color: _colors.border)),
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
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _colors.text,
          ),
        ),
        const SizedBox(height: 6),
        _buildStatus(),
      ],
    ),
  );

  Widget _buildStatus() {
    final (color, text) = _viewModel.latencyMs != null
        ? (_colors.green, '${_viewModel.latencyMs} ms')
        : _viewModel.errorMessage != null
        ? (_colors.red, 'Sin conexión')
        : (_colors.muted, 'Conectando...');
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
          Text(
            'Base de datos',
            style: TextStyle(fontSize: 13, color: _colors.muted),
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
    color: _colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: _colors.border),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        borderRadius: BorderRadius.circular(8),
        icon: Icon(Icons.expand_more, size: 20, color: _colors.muted),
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
                style: TextStyle(color: _colors.red),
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
    color: _colors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 1,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _colors.border),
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
              color: _colors.blue,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: _codeStyle.copyWith(fontSize: 16),
              ),
            ),
            Icon(Icons.chevron_right, size: 24, color: _colors.muted),
          ],
        ),
      ),
    ),
  );

  Widget _buildNavigationBar() => DecoratedBox(
    // The bar's own background would cover the line otherwise.
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: _colors.border)),
    ),
    child: NavigationBar(
      height: 68,
      selectedIndex: _tab,
      onDestinationSelected: _selectTab,
      backgroundColor: _colors.background,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? _colors.blue
              : _colors.muted,
        ),
      ),
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.storage, color: _colors.muted),
          selectedIcon: Icon(Icons.storage, color: _colors.blue),
          label: 'Explorar',
        ),
        NavigationDestination(
          icon: Icon(Icons.terminal, color: _colors.muted),
          selectedIcon: Icon(Icons.terminal, color: _colors.blue),
          label: 'Consola SQL',
        ),
      ],
    ),
  );
}
