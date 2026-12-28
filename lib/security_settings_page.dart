import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'guardatos_backup.dart';

class SecuritySettingsPage extends StatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  static const _passwordKey = 'guardatos_password_hash';
  static const _profileKey = 'guardatos_user_profile';
  final _storage = const FlutterSecureStorage();
  final _currentPassword = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _name = TextEditingController();
  final _identity = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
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
    _name.dispose();
    _identity.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait([
        _storage.read(key: _passwordKey),
        _storage.read(key: _profileKey),
      ]);
      if (values[1] != null) {
        final profile = Map<String, dynamic>.from(jsonDecode(values[1]!) as Map);
        _name.text = (profile['name'] ?? '').toString();
        _identity.text = (profile['identity'] ?? '').toString();
        _phone.text = (profile['phone'] ?? '').toString();
        _email.text = (profile['email'] ?? '').toString();
      }
      if (mounted) setState(() {
        _enabled = values[0] != null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
      _message('No se pudieron cargar todos los ajustes.');
    }
  }

  String _hash(String value) => sha256.convert(value.codeUnits).toString();

  Future<void> _saveProfile() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _message('Escribe el nombre que aparecerá en el saludo.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _storage.write(key: _profileKey, value: jsonEncode({
        'name': name,
        'identity': _identity.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
      }));
      _message('Datos personales guardados.');
    } catch (_) {
      _message('No se pudieron guardar los datos personales.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _savePassword() async {
    final value = _password.text.trim();
    if (_enabled) {
      final currentHash = await _storage.read(key: _passwordKey);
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
      await _storage.write(key: _passwordKey, value: _hash(value));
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

  Future<void> _removePassword() async {
    final currentHash = await _storage.read(key: _passwordKey);
    if (currentHash == null) return;
    if (_hash(_currentPassword.text.trim()) != currentHash) {
      _message('La contraseña actual no es correcta.');
      return;
    }
    await _storage.delete(key: _passwordKey);
    if (!mounted) return;
    setState(() {
      _enabled = false;
      _currentPassword.clear();
      _password.clear();
      _confirm.clear();
    });
    _message('La protección por contraseña fue desactivada.');
  }

  Future<String?> _askBackupPassword({required String title}) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Contraseña del respaldo',
            helperText: 'Usa al menos 8 caracteres y guárdala en un lugar seguro.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Continuar')),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return null;
    if (result.length < 8) {
      _message('La contraseña del respaldo debe tener al menos 8 caracteres.');
      return null;
    }
    return result;
  }

  Future<void> _createBackup() async {
    final password = await _askBackupPassword(title: 'Crear respaldo cifrado');
    if (password == null) return;
    try {
      await GuarDatosBackup.exportBackup(password);
      _message('Prepara y comparte el archivo de respaldo.');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _restoreBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cargar respaldo'),
        content: const Text('La información guardada actualmente en este teléfono será sustituida por la del respaldo. La contraseña de acceso de este teléfono se conservará. ¿Deseas continuar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Continuar')),
        ],
      ),
    );
    if (confirmed != true) return;
    final password = await _askBackupPassword(title: 'Abrir respaldo');
    if (password == null) return;
    try {
      final restored = await GuarDatosBackup.importBackup(password);
      if (restored) {
        await _load();
        _message('Respaldo cargado correctamente.');
      }
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFF138E85)),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
  );

  Widget _section(String title, String subtitle, IconData icon, List<Widget> children) => Card(
    elevation: 0,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: const Color(0xFF138E85), size: 24),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 3),
            Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
          ])),
        ]),
        const SizedBox(height: 16),
        ...children,
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configuración', style: TextStyle(fontWeight: FontWeight.w800))),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _section('Datos personales', 'Personaliza el saludo que aparece al abrir GuarDatos.', Icons.person_rounded, [
              TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: _decoration('Nombre y apellidos', Icons.badge_outlined)),
              const SizedBox(height: 11),
              TextField(controller: _identity, keyboardType: TextInputType.number, decoration: _decoration('Número de identidad (opcional)', Icons.credit_card_rounded)),
              const SizedBox(height: 11),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: _decoration('Teléfono (opcional)', Icons.phone_rounded)),
              const SizedBox(height: 11),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: _decoration('Correo electrónico (opcional)', Icons.email_rounded)),
              const SizedBox(height: 15),
              SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(
                onPressed: _saving ? null : _saveProfile,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Guardar datos personales'),
              )),
            ]),
            const SizedBox(height: 14),
            _section('Respaldo de información', 'Guarda o recupera tus tarjetas, documentos, fotos, transferencias y preferencias.', Icons.backup_rounded, [
              SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(
                onPressed: _createBackup,
                icon: const Icon(Icons.upload_rounded),
                label: const Text('Crear y compartir respaldo'),
              )),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, height: 48, child: OutlinedButton.icon(
                onPressed: _restoreBackup,
                icon: const Icon(Icons.restore_rounded),
                label: const Text('Cargar respaldo'),
              )),
              const SizedBox(height: 10),
              Text('El archivo .guardatos está cifrado con una contraseña que tú eliges. No se incluye la contraseña de acceso de la aplicación; al restaurar se conserva la que tenga este teléfono. Si olvidas la contraseña del respaldo, no se podrá abrir.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
            ]),
            const SizedBox(height: 14),
            _section('Seguridad de acceso', 'La contraseña de entrada a la aplicación es opcional.', Icons.shield_rounded, [
              Text(_enabled ? 'La contraseña está activada.' : 'No tienes contraseña de acceso configurada.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 14),
              if (_enabled) ...[
                TextField(controller: _currentPassword, obscureText: _obscure, decoration: _decoration('Contraseña actual', Icons.lock_rounded).copyWith(suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded)))),
                const SizedBox(height: 11),
              ],
              TextField(controller: _password, obscureText: _obscure, decoration: _decoration('Nueva contraseña', Icons.lock_rounded)),
              const SizedBox(height: 11),
              TextField(controller: _confirm, obscureText: _obscure, decoration: _decoration('Confirmar nueva contraseña', Icons.lock_outline_rounded)),
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, height: 48, child: FilledButton(
                onPressed: _saving ? null : _savePassword,
                child: Text(_enabled ? 'Guardar nueva contraseña' : 'Activar contraseña'),
              )),
              if (_enabled) ...[
                const SizedBox(height: 8),
                SizedBox(width: double.infinity, child: TextButton(
                  onPressed: _removePassword,
                  child: const Text('Desactivar contraseña'),
                )),
              ],
              const SizedBox(height: 8),
              Text('Si olvidas la contraseña de acceso, no existe recuperación automática.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
            ]),
          ],
        ),
  );
}
