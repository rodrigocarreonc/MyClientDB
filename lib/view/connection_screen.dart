import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '3306');
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _secure = true;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ConnectionViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cliente MySQL')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _hostController,
              decoration: const InputDecoration(labelText: 'Host'),
            ),
            TextField(
              controller: _portController,
              decoration: const InputDecoration(labelText: 'Puerto'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _userController,
              decoration: const InputDecoration(labelText: 'Usuario'),
            ),
            TextField(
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

            if (viewModel.isLoading)
              const CircularProgressIndicator()
            else
              ElevatedButton(
                onPressed: () {
                  viewModel.connect(
                    _hostController.text,
                    int.parse(_portController.text),
                    _userController.text,
                    _passController.text,
                    secure: _secure,
                  );
                },
                child: const Text('Probar Conexión'),
              ),

            const SizedBox(height: 16),
            if (viewModel.isSuccess)
              const Text('¡Conexión Exitosa!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            if (viewModel.errorMessage != null)
              Text(viewModel.errorMessage!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }
}