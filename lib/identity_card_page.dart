import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as crypt;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class IdentityCardPage extends StatefulWidget {
  const IdentityCardPage({super.key});

  @override
  State<IdentityCardPage> createState() => _IdentityCardPageState();
}

class _IdentityCardPageState extends State<IdentityCardPage> {
  static const _storage = FlutterSecureStorage();
  static const _dataKey = 'guardatos_identity_card_v1';
  static const _encryptionKey = 'guardatos_identity_photo_key_v1';
  static const _photoFileName = 'identity_card_photo.enc';

  final _formKey = GlobalKey<FormState>();
  final _numberController = TextEditingController();
  final _tomoController = TextEditingController();
  final _folioController = TextEditingController();
  final _picker = ImagePicker();

  String? _bloodGroup;
  File? _selectedPhoto;
  Uint8List? _photoBytes;
  bool _loading = true;
  bool _saving = false;

  static const _ink = Color(0xFF10253D);
  static const _teal = Color(0xFF138E85);

  @override
  void initState() {
    super.initState();
    _loadSavedCard();
  }

  @override
  void dispose() {
    _numberController.dispose();
    _tomoController.dispose();
    _folioController.dispose();
    super.dispose();
  }

  Future<crypt.Key> _getEncryptionKey() async {
    var encoded = await _storage.read(key: _encryptionKey);
    if (encoded == null) {
      final key = crypt.Key.fromSecureRandom(32);
      encoded = base64Encode(key.bytes);
      await _storage.write(key: _encryptionKey, value: encoded);
    }
    return crypt.Key(base64Decode(encoded));
  }

  Future<File> _encryptedPhotoFile() async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/$_photoFileName');
  }

  Future<void> _loadSavedCard() async {
    try {
      final saved = await _storage.read(key: _dataKey);
      if (saved != null) {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        _numberController.text = (data['number'] ?? '').toString();
        _tomoController.text = (data['tomo'] ?? '').toString();
        _folioController.text = (data['folio'] ?? '').toString();
        _bloodGroup = data['bloodGroup'] as String?;
      }

      final encryptedFile = await _encryptedPhotoFile();
      if (await encryptedFile.exists()) {
        final allBytes = await encryptedFile.readAsBytes();
        if (allBytes.length > 16) {
          final key = await _getEncryptionKey();
          final iv = crypt.IV(Uint8List.fromList(allBytes.sublist(0, 16)));
          final encrypted = crypt.Encrypted(
            Uint8List.fromList(allBytes.sublist(16)),
          );
          final bytes = crypt.Encrypter(
            crypt.AES(key, mode: crypt.AESMode.cbc),
          ).decryptBytes(encrypted, iv: iv);
          _photoBytes = Uint8List.fromList(bytes);
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudieron leer los datos guardados.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _shareIdentity() async {
    final details = [
      'Carné de identidad cubano',
      'Número: ${_numberController.text.trim()}',
      if (_tomoController.text.trim().isNotEmpty) 'Tomo: ${_tomoController.text.trim()}',
      if (_folioController.text.trim().isNotEmpty) 'Folio: ${_folioController.text.trim()}',
      if (_bloodGroup != null) 'Grupo sanguíneo: $_bloodGroup',
      '',
      'Compartido desde GuarDatos.',
    ].join('\n');
    await Share.share(details, subject: 'Carné de identidad');
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 86,
        maxWidth: 1800,
      );
      if (image == null) return;
      final selected = File(image.path);
      final bytes = await selected.readAsBytes();
      setState(() {
        _selectedPhoto = selected;
        _photoBytes = bytes;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir la cámara o galería.')),
        );
      }
    }
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE2E9),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Añadir foto del carnet',
                style: TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: _teal),
                title: const Text('Tomar foto ahora'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: _teal),
                title: const Text('Elegir de la galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveCard() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'number': _numberController.text.trim(),
        'tomo': _tomoController.text.trim(),
        'folio': _folioController.text.trim(),
        'bloodGroup': _bloodGroup,
      };
      await _storage.write(key: _dataKey, value: jsonEncode(data));

      if (_selectedPhoto != null || _photoBytes != null) {
        final originalBytes = _selectedPhoto != null
            ? await _selectedPhoto!.readAsBytes()
            : _photoBytes!;
        final key = await _getEncryptionKey();
        final iv = crypt.IV.fromSecureRandom(16);
        final encrypted = crypt.Encrypter(
          crypt.AES(key, mode: crypt.AESMode.cbc),
        ).encryptBytes(originalBytes, iv: iv);
        final output = Uint8List.fromList([...iv.bytes, ...encrypted.bytes]);
        final destination = await _encryptedPhotoFile();
        await destination.writeAsBytes(output, flush: true);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Carnet de identidad guardado correctamente.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo guardar el carnet. Inténtalo otra vez.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionTitle(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
              color: _ink, fontSize: 18, fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(
              color: Color(0xFF8491A2), fontSize: 12,
            )),
          ],
        ),
      );

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _teal),
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFE9EDF2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: _teal, width: 1.4),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carnet de identidad',
          style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [IconButton(tooltip: 'Compartir datos', onPressed: _loading ? null : _shareIdentity, icon: const Icon(Icons.share_rounded))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _teal))
          : SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF153D5B), Color(0xFF168D88)],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.badge_rounded, color: Colors.white, size: 34),
                          SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Tu identificación',
                                  style: TextStyle(color: Colors.white,
                                    fontSize: 17, fontWeight: FontWeight.w800)),
                                SizedBox(height: 4),
                                Text('Guarda los datos y una imagen de tu carnet.',
                                  style: TextStyle(color: Colors.white70, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    _sectionTitle('Datos del carnet', 'El número de identidad es obligatorio.'),
                    TextFormField(
                      controller: _numberController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      decoration: _decoration('Número de identidad (11 dígitos)', Icons.numbers_rounded),
                      validator: (value) {
                        final number = value?.trim() ?? '';
                        if (number.isEmpty) return 'El número de carnet es obligatorio.';
                        if (!RegExp(r'^\d{11}$').hasMatch(number)) {
                          return 'Debe contener exactamente 11 dígitos.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tomoController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: _decoration('Tomo (opcional)', Icons.menu_book_rounded),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _folioController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: _decoration('Folio (opcional)', Icons.description_rounded),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    DropdownButtonFormField<String>(
                      value: _bloodGroup,
                      decoration: _decoration('Grupo sanguíneo (opcional)', Icons.bloodtype_rounded),
                      items: const [
                        DropdownMenuItem(value: 'A+', child: Text('A+')),
                        DropdownMenuItem(value: 'A-', child: Text('A−')),
                        DropdownMenuItem(value: 'B+', child: Text('B+')),
                        DropdownMenuItem(value: 'B-', child: Text('B−')),
                        DropdownMenuItem(value: 'AB+', child: Text('AB+')),
                        DropdownMenuItem(value: 'AB-', child: Text('AB−')),
                        DropdownMenuItem(value: 'O+', child: Text('O+')),
                        DropdownMenuItem(value: 'O-', child: Text('O−')),
                      ],
                      onChanged: (value) => setState(() => _bloodGroup = value),
                    ),
                    const SizedBox(height: 26),
                    _sectionTitle('Foto del carnet', 'Puedes tomarla con la cámara o elegirla de tu galería.'),
                    InkWell(
                      onTap: _showPhotoOptions,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        height: 190,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4F7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFDDE5EB)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _photoBytes == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_rounded, size: 38, color: _teal),
                                  SizedBox(height: 9),
                                  Text('Añadir foto del carnet',
                                    style: TextStyle(color: _ink, fontWeight: FontWeight.w700)),
                                  SizedBox(height: 4),
                                  Text('Toca aquí para usar la cámara o galería',
                                    style: TextStyle(color: Color(0xFF8491A2), fontSize: 11)),
                                ],
                              )
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_photoBytes!, fit: BoxFit.contain),
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        onPressed: _showPhotoOptions,
                                        icon: const Icon(Icons.edit_rounded, color: _teal),
                                        tooltip: 'Cambiar foto',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'La foto se guarda en el almacenamiento privado de la aplicación y cifrada.',
                      style: TextStyle(color: Color(0xFF8995A4), fontSize: 11),
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveCard,
                        icon: _saving
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.lock_rounded),
                        label: Text(_saving ? 'Guardando...' : 'Guardar carnet'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
