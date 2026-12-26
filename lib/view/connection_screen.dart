import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/viewmodel/connection_list_viewmodel.dart';
import 'package:provider/provider.dart';

/// Form to create a connection, or edit [connection] when given.
class ConnectionScreen extends StatefulWidget {
  final DbConnection? connection;
  const ConnectionScreen({super.key, this.connection});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _id =
      widget.connection?.id ?? '${DateTime.now().microsecondsSinceEpoch}';
  late final _nameController = TextEditingController(text: widget.connection?.name);
  late final _hostController = TextEditingController(text: widget.connection?.host);
  late final _portController = TextEditingController(text: '${widget.connection?.port ?? 3306}');
  late final _userController = TextEditingController(text: widget.connection?.user);
  late final _passController = TextEditingController(text: widget.connection?.password);
  late final _databaseController = TextEditingController(text: widget.connection?.database);
  late Environment _environment = widget.connection?.environment ?? Environment.development;
  late bool _secure = widget.connection?.secure ?? true;
  late final _tester = context.read<ConnectionListViewModel>().newTester();
  bool _showPassword = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _userController.dispose();
    _passController.dispose();
    _databaseController.dispose();
    _tester.dispose();
    super.dispose();
  }

  /// Null when the form has invalid fields.
  DbConnection? _readForm() {
    if (!_formKey.currentState!.validate()) return null;
    final host = _hostController.text.trim();
    final port = int.parse(_portController.text);
    final previous = widget.connection;
    final sameServer = previous?.host == host && previous?.port == port;
    return DbConnection(
      id: _id,
      name: _nameController.text.trim(),
      host: host,
      port: port,
      user: _userController.text.trim(),
      password: _passController.text,
      database: _databaseController.text.trim(),
      secure: _secure,
      environment: _environment,
      lastConnectedAt: sameServer ? previous?.lastConnectedAt : null,
    );
  }

  void _test() {
    final connection = _readForm();
    if (connection != null) _tester.connect(connection);
  }

  Future<void> _save() async {
    final connection = _readForm();
    if (connection == null) return;
    setState(() => _isSaving = true);
    try {
      await context.read<ConnectionListViewModel>().save(connection);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $e')),
      );
    }
  }

  String? _required(String? value) =>
      value!.trim().isEmpty ? 'Campo obligatorio' : null;

  String? _validPort(String? value) {
    final port = int.tryParse(value!);
    return port == null || port < 1 || port > 65535 ? 'Puerto inválido' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        leadingWidth: 60,
        titleSpacing: 16,
        centerTitle: false,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Center(
            child: IconButton.outlined(
              tooltip: 'Cerrar',
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.muted,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.close, size: 20),
            ),
          ),
        ),
        title: Text(
          widget.connection == null ? 'Nueva Conexión' : 'Editar Conexión',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: _buildForm(),
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildForm() => Form(
    key: _formKey,
    // A result shown next to different data would be misleading.
    onChanged: _tester.reset,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField('Alias', _nameController, code: false, hint: 'Opcional'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _buildField(
                'Host / IP',
                _hostController,
                keyboardType: TextInputType.url,
                validator: _required,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildField(
                'Puerto',
                _portController,
                keyboardType: TextInputType.number,
                validator: _validPort,
              ),
            ),
          ],
        ),
        _buildField('Usuario', _userController, validator: _required),
        _buildField(
          'Contraseña',
          _passController,
          obscureText: !_showPassword,
          suffixIcon: IconButton(
            tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
            onPressed: () => setState(() => _showPassword = !_showPassword),
            icon: Icon(
              _showPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppColors.muted,
            ),
          ),
        ),
        _buildAdvancedOptions(),
        const SizedBox(height: 16),
        _buildEnvironmentPicker(),
      ],
    ),
  );

  Widget _buildField(
    String label,
    TextEditingController controller, {
    bool code = true,
    String? hint,
    Color fillColor = Colors.white,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(label, style: _labelStyle)),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: TextFormField(
              key: ValueKey(label),
              controller: controller,
              keyboardType: keyboardType,
              obscureText: obscureText,
              autocorrect: !code,
              enableSuggestions: !code,
              validator: validator,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.text,
                fontFamily: code ? 'monospace' : null,
                fontFamilyFallback: code ? const ['Menlo'] : null,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: AppColors.muted),
                errorMaxLines: 2,
                suffixIcon: suffixIcon,
                filled: true,
                fillColor: fillColor,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: border,
                enabledBorder: border,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedOptions() => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    child: ExpansionTile(
      initiallyExpanded: true,
      // Keeps the database field, and its text, while collapsed.
      maintainState: true,
      shape: const Border(),
      collapsedShape: const Border(),
      dense: true,
      iconColor: AppColors.muted,
      collapsedIconColor: AppColors.muted,
      title: const Text(
        'Opciones avanzadas',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.text,
        ),
      ),
      children: [
        const Divider(height: 1, color: AppColors.border),
        SwitchListTile(
          title: const Text(
            'SSL / TLS',
            style: TextStyle(fontSize: 15, color: AppColors.text),
          ),
          subtitle: const Text(
            'Cifrar tráfico remoto',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.green,
          value: _secure,
          onChanged: (v) {
            setState(() => _secure = v);
            _tester.reset();
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildField(
            'Base de datos por defecto',
            _databaseController,
            hint: 'Opcional',
            fillColor: AppColors.background,
          ),
        ),
      ],
    ),
  );

  Widget _buildEnvironmentPicker() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Color de entorno: ${_environment.label}', style: _labelStyle),
      // Undoes the touch-area margin so the first dot lines up with the fields.
      Transform.translate(
        offset: const Offset(-5, 0),
        child: Row(
          children: [
            for (final environment in Environment.values)
              _buildEnvironmentDot(environment),
          ],
        ),
      ),
    ],
  );

  Widget _buildEnvironmentDot(Environment environment) {
    final selected = environment == _environment;
    return Semantics(
      selected: selected,
      child: IconButton(
        tooltip: environment.label,
        padding: EdgeInsets.zero,
        onPressed: () => setState(() => _environment = environment),
        icon: Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.blue : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: environment.color.withValues(alpha: selected ? 1 : 0.75),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: _tester,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_tester.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _tester.errorMessage!,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.red),
                  ),
                ),
              Row(
                children: [
                  Expanded(child: _buildTestButton()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: _buttonShape,
                        textStyle: _buttonTextStyle,
                      ),
                      child: const Text('Guardar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildTestButton() => OutlinedButton(
    onPressed: _tester.isLoading ? null : _test,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      foregroundColor: _tester.isSuccess ? AppColors.green : AppColors.text,
      side: const BorderSide(color: AppColors.border),
      shape: _buttonShape,
      textStyle: _buttonTextStyle,
    ),
    child: _tester.isLoading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Probando conexión',
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: _tester.isSuccess
                ? Row(
                    children: [
                      const Icon(Icons.check, size: 18),
                      const SizedBox(width: 4),
                      Text('Conectado (${_tester.latencyMs} ms)'),
                    ],
                  )
                : const Text('Probar conexión'),
          ),
  );

  static const _labelStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
  );
  static const _buttonTextStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
}
