import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';

class PersonalDocumentPage extends StatefulWidget {
  const PersonalDocumentPage({super.key, required this.type});
  final String type; // health or driving

  @override
  State<PersonalDocumentPage> createState() => _PersonalDocumentPageState();
}

class _PersonalDocumentPageState extends State<PersonalDocumentPage> {
  final _storage = const FlutterSecureStorage();
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _fields = {};
  String? _bloodGroup;
  String? _category;
  bool _loading = true;
  bool _saving = false;

  bool get _health => widget.type == 'health';
  String get _storageKey => _health ? 'guardatos_health_document' : 'guardatos_driving_document';

  List<String> get _fieldNames => _health
      ? ['name', 'center', 'doctor', 'emergencyPhone', 'notes']
      : ['number', 'issuedAt', 'expiresAt', 'authority'];

  @override
  void initState() {
    super.initState();
    for (final name in _fieldNames) {
      _fields[name] = TextEditingController();
    }
    _load();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in _fields.entries) {
          entry.value.text = (data[entry.key] ?? '').toString();
        }
        _bloodGroup = data['bloodGroup'] as String?;
        _category = data['category'] as String?;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudieron cargar los datos guardados.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _shareDocument() async {
    final title = _health ? 'Carnet de salud' : 'Licencia de conducción';
    final lines = <String>[
      title,
      for (final entry in _fields.entries)
        if (entry.value.text.trim().isNotEmpty)
          '${_fieldLabel(entry.key)}: ${entry.value.text.trim()}',
      if (_bloodGroup != null && _health) 'Grupo sanguíneo: $_bloodGroup',
      if (_category != null && !_health) 'Categoría: $_category',
      '',
      'Compartido desde GuarDatos.',
    ];
    await Share.share(lines.join('\n'), subject: title);
  }

  String _fieldLabel(String key) {
    const labels = {
      'name': 'Nombre', 'center': 'Centro médico', 'doctor': 'Médico/consultorio',
      'emergencyPhone': 'Teléfono de emergencia', 'notes': 'Notas',
      'number': 'Número de licencia', 'issuedAt': 'Expedición',
      'expiresAt': 'Vencimiento', 'authority': 'Autoridad',
    };
    return labels[key] ?? key;
  }

  Future<void> _pickDate(String field) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
      helpText: field == 'issuedAt' ? 'Fecha de expedición' : 'Fecha de vencimiento',
    );
    if (selected == null) return;
    _fields[field]!.text =
        '${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year}';
    setState(() {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        for (final entry in _fields.entries) entry.key: entry.value.text.trim(),
        if (_health) 'bloodGroup': _bloodGroup,
        if (!_health) 'category': _category,
      };
      await _storage.write(key: _storageKey, value: jsonEncode(data));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Documento guardado correctamente.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar el documento.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFF138E85)),
    filled: true,
    fillColor: const Color(0xFFF4F6F9),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE7EBF0))),
  );

  Widget _textField(String key, String label, IconData icon, {bool required = false, int lines = 1}) {
    final isDate = key == 'issuedAt' || key == 'expiresAt';
    return TextFormField(
      controller: _fields[key],
      readOnly: isDate,
      onTap: isDate ? () => _pickDate(key) : null,
      maxLines: lines,
      decoration: _decoration(label, icon),
      validator: required
          ? (value) => (value ?? '').trim().isEmpty ? 'Este campo es obligatorio.' : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _health ? 'Carnet de salud' : 'Licencia de conducción';
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [IconButton(tooltip: 'Compartir datos', onPressed: _loading ? null : _shareDocument, icon: const Icon(Icons.share_rounded))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF153D5B), Color(0xFF168D88)]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(children: [
                        Icon(_health ? Icons.health_and_safety_rounded : Icons.directions_car_rounded, color: Colors.white, size: 34),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          const Text('Información privada guardada en este teléfono.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ])),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    if (_health) ...[
                      _textField('name', 'Nombre completo', Icons.person_rounded),
                      const SizedBox(height: 13),
                      _textField('center', 'Policlínico / centro de salud', Icons.local_hospital_rounded),
                      const SizedBox(height: 13),
                      _textField('doctor', 'Consultorio / médico de familia', Icons.medical_services_rounded),
                      const SizedBox(height: 13),
                      DropdownButtonFormField<String>(
                        value: _bloodGroup,
                        decoration: _decoration('Grupo sanguíneo (opcional)', Icons.bloodtype_rounded),
                        items: const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                            .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                        onChanged: (v) => setState(() => _bloodGroup = v),
                      ),
                      const SizedBox(height: 13),
                      _textField('emergencyPhone', 'Teléfono de emergencia', Icons.phone_rounded),
                      const SizedBox(height: 13),
                      _textField('notes', 'Notas (opcional)', Icons.notes_rounded, lines: 3),
                    ] else ...[
                      _textField('number', 'Número de licencia', Icons.badge_rounded, required: true),
                      const SizedBox(height: 13),
                      DropdownButtonFormField<String>(
                        value: _category,
                        decoration: _decoration('Categoría', Icons.directions_car_rounded),
                        items: const ['A', 'B', 'C', 'D', 'E', 'A-B', 'B-C', 'C-D', 'D-E']
                            .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                        onChanged: (v) => setState(() => _category = v),
                      ),
                      const SizedBox(height: 13),
                      _textField('issuedAt', 'Fecha de expedición', Icons.event_available_rounded),
                      const SizedBox(height: 13),
                      _textField('expiresAt', 'Fecha de vencimiento', Icons.event_busy_rounded),
                      const SizedBox(height: 13),
                      _textField('authority', 'Autoridad que la expide', Icons.account_balance_rounded),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_rounded),
                        label: Text(_saving ? 'Guardando...' : 'Guardar documento'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF10253D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Los datos se guardan localmente mediante el almacenamiento seguro de Android.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF8793A2), fontSize: 11)),
                  ],
                ),
              ),
            ),
    );
  }
}
