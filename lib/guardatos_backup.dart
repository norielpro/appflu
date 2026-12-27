import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class GuarDatosBackup {
  static const _storage = FlutterSecureStorage();
  static const _format = 'GUARDATOS_BACKUP';
  static const _version = 1;
  static const _passwordKey = 'guardatos_password_hash';

  static Future<void> exportBackup(String password) async {
    if (password.length < 8) throw Exception('La clave del respaldo debe tener al menos 8 caracteres.');
    final all = await _storage.readAll();
    all.remove(_passwordKey); // La protección de acceso del teléfono no se sustituye al restaurar.
    final payload = <String, dynamic>{
      'format': _format,
      'version': _version,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'data': all,
    };
    final salt = _randomBytes(16);
    final iv = _randomBytes(16);
    final derived = _pbkdf2(utf8.encode(password), salt, 120000, 64);
    final encryptionKey = derived.sublist(0, 32);
    final macKey = derived.sublist(32, 64);
    final encrypted = enc.Encrypter(enc.AES(enc.Key(Uint8List.fromList(encryptionKey)), mode: enc.AESMode.cbc))
        .encryptBytes(utf8.encode(jsonEncode(payload)), iv: enc.IV(Uint8List.fromList(iv)));
    final authenticated = <int>[...salt, ...iv, ...encrypted.bytes];
    final mac = Hmac(sha256, macKey).convert(authenticated).bytes;
    final fileContents = utf8.encode(jsonEncode({
      'format': _format,
      'version': _version,
      'salt': base64Encode(salt),
      'iv': base64Encode(iv),
      'ciphertext': base64Encode(encrypted.bytes),
      'mac': base64Encode(mac),
    }));
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/GuarDatos_respaldo_${DateTime.now().millisecondsSinceEpoch}.guardatos');
    await file.writeAsBytes(fileContents, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'Respaldo cifrado de GuarDatos');
  }

  static Future<void> importBackup(String password) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['guardatos'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final bytes = picked.files.single.bytes;
    if (bytes == null) throw Exception('No se pudo leer el archivo seleccionado.');
    final outer = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (outer['format'] != _format || outer['version'] != _version) {
      throw Exception('El archivo no es un respaldo compatible de GuarDatos.');
    }
    final salt = base64Decode(outer['salt'] as String);
    final iv = base64Decode(outer['iv'] as String);
    final ciphertext = base64Decode(outer['ciphertext'] as String);
    final suppliedMac = base64Decode(outer['mac'] as String);
    final derived = _pbkdf2(utf8.encode(password), salt, 120000, 64);
    final encryptionKey = derived.sublist(0, 32);
    final macKey = derived.sublist(32, 64);
    final authenticated = <int>[...salt, ...iv, ...ciphertext];
    final expectedMac = Hmac(sha256, macKey).convert(authenticated).bytes;
    if (!_constantTimeEquals(suppliedMac, expectedMac)) {
      throw Exception('La contraseña es incorrecta o el respaldo está dañado.');
    }
    final clear = enc.Encrypter(enc.AES(enc.Key(Uint8List.fromList(encryptionKey)), mode: enc.AESMode.cbc))
        .decryptBytes(enc.Encrypted(Uint8List.fromList(ciphertext)), iv: enc.IV(Uint8List.fromList(iv)));
    final payload = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    if (payload['format'] != _format || payload['version'] != _version || payload['data'] is! Map) {
      throw Exception('El contenido del respaldo no es válido.');
    }
    final restored = Map<String, String>.from((payload['data'] as Map).map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    ));

    // Se conserva la contraseña de acceso que ya esté configurada en este teléfono.
    final current = await _storage.readAll();
    final currentPasswordHash = current[_passwordKey];
    final confirmed = await _confirmReplace();
    if (!confirmed) return;
    try {
      await _storage.deleteAll();
      for (final entry in restored.entries) {
        await _storage.write(key: entry.key, value: entry.value);
      }
      if (currentPasswordHash != null) {
        await _storage.write(key: _passwordKey, value: currentPasswordHash);
      }
    } catch (_) {
      // Si falla la restauración, intenta devolver el contenido anterior.
      await _storage.deleteAll();
      for (final entry in current.entries) {
        await _storage.write(key: entry.key, value: entry.value);
      }
      rethrow;
    }
  }

  static Future<bool> _confirmReplace() async {
    // La confirmación se realiza desde la pantalla de ajustes antes de llamar al método.
    return true;
  }

  static List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  static List<int> _pbkdf2(List<int> password, List<int> salt, int iterations, int length) {
    final hmac = Hmac(sha256, password);
    final result = <int>[];
    for (var block = 1; result.length < length; block++) {
      final blockInput = <int>[...salt, (block >> 24) & 255, (block >> 16) & 255, (block >> 8) & 255, block & 255];
      var u = hmac.convert(blockInput).bytes;
      var accumulator = List<int>.from(u);
      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < accumulator.length; j++) {
          accumulator[j] ^= u[j];
        }
      }
      result.addAll(accumulator);
    }
    return result.sublist(0, length);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
