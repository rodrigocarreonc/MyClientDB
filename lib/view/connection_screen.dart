import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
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
  late Environment _environment = widget.connection?.environment ?? Environment.development;
  late bool _secure = widget.connection?.secure ?? true;
  late final _tester = context.read<ConnectionListViewModel>().newTester();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _userController.dispose();
    _passController.dispose();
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
        title: Text(widget.connection == null ? 'Nueva conexión' : 'Editar conexión'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Alias (opcional)'),
              ),
              DropdownButtonFormField<Environment>(
                initialValue: _environment,
                decoration: const InputDecoration(labelText: 'Entorno'),
                items: [
                  for (final environment in Environment.values)
                    DropdownMenuItem(
                      value: environment,
                      child: Text(environment.label),
                    ),
                ],
                onChanged: (v) => _environment = v!,
              ),
              TextFormField(
                controller: _hostController,
                decoration: const InputDecoration(labelText: 'Host'),
                validator: _required,
              ),
              TextFormField(
                controller: _portController,
                decoration: const InputDecoration(labelText: 'Puerto'),
                keyboardType: TextInputType.number,
                validator: _validPort,
              ),
              TextFormField(
                controller: _userController,
                decoration: const InputDecoration(labelText: 'Usuario'),
                validator: _required,
              ),
              TextFormField(
                controller: _passController,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                obscureText: true,
              ),
              SwitchListTile(
                title: const Text('Usar SSL'),
                value: _secure,
                onChanged: (v) => setState(() => _secure = v),
              ),
              const SizedBox(height: 24),
              ListenableBuilder(
                listenable: _tester,
                builder: (context, _) => Column(
                  children: [
                    if (_tester.isLoading)
                      const CircularProgressIndicator()
                    else
                      OutlinedButton(
                        onPressed: _test,
                        child: const Text('Probar Conexión'),
                      ),
                    if (_tester.isSuccess)
                      const Text('¡Conexión Exitosa!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    if (_tester.errorMessage != null)
                      Text(_tester.errorMessage!, style: const TextStyle(color: Colors.red)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
