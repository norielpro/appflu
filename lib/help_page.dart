import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _email = 'norieltextusa@gmail.com';

  Future<void> _contact(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: _email,
      queryParameters: {'subject': 'Ayuda con GuarDatos'},
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        await Clipboard.setData(const ClipboardData(text: _email));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el correo. Email copiado.')),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      await Clipboard.setData(const ClipboardData(text: _email));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email copiado al portapapeles.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda y soporte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF19B7A5), Color(0xFF087F88)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.support_agent_rounded, color: Colors.white, size: 34),
                SizedBox(height: 14),
                Text('Estamos para ayudarte',
                    style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                SizedBox(height: 7),
                Text('Aquí tienes una guía rápida para comenzar a usar GuarDatos.',
                    style: TextStyle(color: Colors.white, height: 1.45)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('CÓMO USAR LA APLICACIÓN',
              style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
          const SizedBox(height: 9),
          _HelpTile(
            icon: Icons.credit_card_rounded,
            title: 'Guardar tarjetas bancarias',
            body: 'En la sección Tarjetas, pulsa “Añadir tarjeta”, completa los datos y guarda. Puedes registrar varias tarjetas y tocar cualquiera para consultar sus opciones.',
          ),
          _HelpTile(
            icon: Icons.badge_rounded,
            title: 'Guardar tus documentos',
            body: 'Desliza entre Identidad, Salud y Conducción. Usa el botón + para añadir documentos. Puedes abrir cada tarjeta para consultar, editar, compartir o eliminar sus datos.',
          ),
          _HelpTile(
            icon: Icons.swap_horiz_rounded,
            title: 'Registrar transferencias',
            body: 'Abre una tarjeta bancaria y entra en Transferencias. Registra los datos de quien envía el dinero, el importe y la fecha. Guarda el movimiento y márcalo como leído cuando lo hayas revisado. Consulta también el historial general y los resúmenes.',
          ),
          _HelpTile(
            icon: Icons.lock_rounded,
            title: 'Proteger tus datos',
            body: 'En Ajustes de seguridad puedes configurar una contraseña de acceso si deseas añadir esta protección. No compartas tu contraseña con otras personas.',
          ),
          _HelpTile(
            icon: Icons.palette_rounded,
            title: 'Cambiar el tema',
            body: 'Usa el botón del sol o la luna en la pantalla principal para alternar entre modo claro y oscuro.',
          ),
          const SizedBox(height: 18),
          Text('CONTACTO Y SOPORTE',
              style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.email_outlined, color: Color(0xFF087F88)),
                  SizedBox(width: 9),
                  Text('Correo electrónico', style: TextStyle(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 9),
                SelectableText(_email, style: TextStyle(color: scheme.onSurface, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 13),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _contact(context),
                    icon: const Icon(Icons.mail_outline_rounded),
                    label: const Text('Escribir al soporte'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087F88), foregroundColor: Colors.white),
                  ),
                ),
                const SizedBox(height: 6),
                Text('La aplicación intentará abrir tu aplicación de correo con el asunto “Ayuda con GuarDatos”.',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Column(children: [
              Text('GuarDatos', style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Una creación de Noriel Morales', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _HelpTile extends StatelessWidget {
  const _HelpTile({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: scheme.onSecondaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(body, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5, height: 1.45)),
          ])),
        ],
      ),
    );
  }
}
