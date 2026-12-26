import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  static const _key = 'guardatos_password_hash';
  final _storage = const FlutterSecureStorage();
  final _currentPassword = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _enabled = false;
  bool _loading = true;
  bool _saving = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _currentPassword.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final hash = await _storage.read(key: _key);
    if (mounted) setState(() {
      _enabled = hash != null;
      _loading = false;
    });
  }

  String _hash(String value) => sha256.convert(value.codeUnits).toString();

  Future<void> _save() async {
    final value = _password.text.trim();
    if (_enabled) {
      final currentHash = await _storage.read(key: _key);
      if (currentHash == null || _hash(_currentPassword.text.trim()) != currentHash) {
        _message('La contraseña actual no es correcta.');
        return;
      }
    }
    if (value.length < 4) {
      _message('La contraseña debe tener al menos 4 caracteres.');
      return;
    }
    if (value != _confirm.text.trim()) {
      _message('Las contraseñas no coinciden.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _storage.write(key: _key, value: _hash(value));
      if (!mounted) return;
      setState(() {
        _enabled = true;
        _currentPassword.clear();
        _password.clear();
        _confirm.clear();
      });
      _message('Contraseña activada correctamente.');
    } catch (_) {
      _message('No se pudo guardar la contraseña.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final currentHash = await _storage.read(key: _key);
    if (currentHash == null) return;
    if (_hash(_currentPassword.text.trim()) != currentHash) {
      _message('La contraseña actual no es correcta.');
      return;
    }
    await _storage.delete(key: _key);
    if (!mounted) return;
    setState(() {
      _enabled = false;
      _currentPassword.clear();
      _password.clear();
      _confirm.clear();
    });
    _message('La protección por contraseña fue desactivada.');
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFF138E85)),
    suffixIcon: IconButton(
      onPressed: () => setState(() => _obscure = !_obscure),
      icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
    ),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Seguridad', style: TextStyle(fontWeight: FontWeight.w800))),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF10253D), Color(0xFF087F75)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(children: [
                const Icon(Icons.shield_rounded, color: Colors.white, size: 38),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Protege GuarDatos', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_enabled ? 'La contraseña está activada.' : 'La contraseña es opcional. Puedes usar la app sin ella.', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ])),
              ]),
            ),
            const SizedBox(height: 24),
            Text(_enabled ? 'Cambiar o quitar contraseña' : 'Crear contraseña de acceso', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF10253D))),
            const SizedBox(height: 8),
            Text(_enabled ? 'Para cambiarla, escribe primero la contraseña actual y después la nueva. Para desactivarla, escribe la contraseña actual.' : 'Si no deseas contraseña, deja esta opción sin configurar y entrarás directamente.', style: const TextStyle(color: Color(0xFF7B8798), fontSize: 12)),
            const SizedBox(height: 18),
            if (_enabled) ...[
              TextField(controller: _currentPassword, obscureText: _obscure, decoration: _decoration('Contraseña actual', Icons.lock_rounded)),
              const SizedBox(height: 12),
            ],
            TextField(controller: _password, obscureText: _obscure, decoration: _decoration('Nueva contraseña', Icons.lock_rounded)),
            const SizedBox(height: 12),
            TextField(controller: _confirm, obscureText: _obscure, decoration: _decoration('Confirmar nueva contraseña', Icons.lock_outline_rounded)),
            const SizedBox(height: 20),
            SizedBox(height: 52, child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10253D), foregroundColor: Colors.white),
              child: Text(_enabled ? 'Guardar nueva contraseña' : 'Activar contraseña'),
            )),
            if (_enabled) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _remove,
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB3261E), padding: const EdgeInsets.symmetric(vertical: 15)),
                child: const Text('Desactivar contraseña'),
              ),
            ],
            const SizedBox(height: 20),
            Text('La contraseña se guarda como una huella digital protegida en el almacenamiento seguro del teléfono. Si la olvidas, no existe recuperación automática.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
          ],
        ),
  );
}
