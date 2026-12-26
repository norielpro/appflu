import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'bank_card_model.dart';
import 'bank_card_form_page.dart';
import 'security_settings_page.dart';
import 'personal_document_page.dart';
import 'package:crypto/crypto.dart';
import 'identity_card_page.dart';

void main() {
  runApp(const GuarDatosApp());
}

class GuarDatosApp extends StatelessWidget {
  const GuarDatosApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF101A2C);
    const teal = Color(0xFF19B7A5);
    return MaterialApp(
      title: 'GuarDatos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          brightness: Brightness.light,
          surface: const Color(0xFFF4F6FA),
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F6FA),
          foregroundColor: ink,
          elevation: 0,
        ),
      ),
      home: const AppLockGate(),
    );
  }
}

class BankCardsView extends StatefulWidget {
  const BankCardsView({super.key});

  @override
  State<BankCardsView> createState() => _BankCardsViewState();
}

class _BankCardsViewState extends State<BankCardsView> {
  int selectedFilter = 0;

  final List<BankCardData> cards = [];
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  bool _loadingCards = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    try {
      final raw = await _storage.read(key: 'guardatos_bank_cards');
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        cards
          ..clear()
          ..addAll(decoded.map((item) => BankCardData.fromJson(
                Map<String, dynamic>.from(item as Map),
              )));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudieron cargar las tarjetas guardadas.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingCards = false);
    }
  }

  Future<void> _persistCards() async {
    await _storage.write(
      key: 'guardatos_bank_cards',
      value: jsonEncode(cards.map((card) => card.toJson()).toList()),
    );
  }

  Future<void> _addCard() async {
    final card = await Navigator.push<BankCardData>(
      context,
      MaterialPageRoute(builder: (_) => const BankCardFormPage()),
    );
    if (card == null || !mounted) return;
    setState(() => cards.add(card));
    await _persistCards();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tarjeta guardada correctamente.')),
      );
    }
  }

  Future<void> _editCard(BankCardData oldCard) async {
    final updated = await Navigator.push<BankCardData>(
      context,
      MaterialPageRoute(builder: (_) => BankCardFormPage(card: oldCard)),
    );
    if (updated == null || !mounted) return;
    final index = cards.indexWhere((card) => card.id == oldCard.id);
    if (index >= 0) {
      setState(() => cards[index] = updated);
      await _persistCards();
    }
  }

  Future<void> _deleteCard(BankCardData card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar tarjeta'),
        content: const Text('¿Quieres eliminar esta tarjeta guardada? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB3261E)),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => cards.removeWhere((item) => item.id == card.id));
    await _persistCards();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tarjeta eliminada.')),
      );
    }
  }

  List<BankCardData> get visibleCards {
    if (selectedFilter == 1) return cards.where((c) => c.currency == 'CUP').toList();
    if (selectedFilter == 2) return cards.where((c) => c.currency == 'MLC').toList();
    if (selectedFilter == 3) return cards.where((c) => c.currency == 'USD').toList();
    return cards;
  }

  void openCard(BankCardData card) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CardActionsSheet(
        card: card,
        onEdit: () => _editCard(card),
        onDelete: () => _deleteCard(card),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = visibleCards;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF19B7A5), Color(0xFF087F88)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF19B7A5).withOpacity(.24),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.shield_rounded, color: Colors.white, size: 25),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('GuarDatos', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFF101A2C), letterSpacing: -.7)),
                          Text('Tus datos, siempre contigo', style: TextStyle(fontSize: 12, color: Color(0xFF7B8798))),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Seguridad',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SecuritySettingsPage()),
                      ),
                      icon: const Icon(Icons.settings_rounded, color: Color(0xFF526176)),
                      style: IconButton.styleFrom(backgroundColor: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tus tarjetas', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: Color(0xFF101A2C), letterSpacing: -.8)),
                          SizedBox(height: 4),
                          Text('Accede a tus datos en segundos', style: TextStyle(color: Color(0xFF7B8798), fontSize: 13)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFE5F5F2), borderRadius: BorderRadius.circular(12)),
                      child: Text('${cards.length} guardadas', style: const TextStyle(color: Color(0xFF087F75), fontWeight: FontWeight.w700, fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 43,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(label: 'Todas', selected: selectedFilter == 0, onTap: () => setState(() => selectedFilter = 0)),
                    _FilterChip(label: 'CUP', selected: selectedFilter == 1, onTap: () => setState(() => selectedFilter = 1)),
                    _FilterChip(label: 'MLC', selected: selectedFilter == 2, onTap: () => setState(() => selectedFilter = 2)),
                    _FilterChip(label: 'USD', selected: selectedFilter == 3, onTap: () => setState(() => selectedFilter = 3)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 17, 20, 0),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(19),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(19),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const IdentityCardPage(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4F2),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.badge_rounded,
                              color: Color(0xFF138E85),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 13),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Carnet de identidad',
                                  style: TextStyle(
                                    color: Color(0xFF10253D),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Número, tomo, folio, grupo sanguíneo y foto',
                                  style: TextStyle(
                                    color: Color(0xFF8491A2),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF8995A4),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: _DocumentShortcut(
                  title: 'Carnet de salud',
                  subtitle: 'Centro médico, médico de familia y datos útiles',
                  icon: Icons.health_and_safety_rounded,
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const PersonalDocumentPage(type: 'health'),
                  )),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: _DocumentShortcut(
                  title: 'Licencia de conducción',
                  subtitle: 'Número, categoría y fechas de vigencia',
                  icon: Icons.directions_car_rounded,
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const PersonalDocumentPage(type: 'driving'),
                  )),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 17, 20, 110),
              sliver: _loadingCards
                  ? const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(35),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  : shown.isEmpty
                      ? SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: const Column(children: [
                              Icon(Icons.credit_card_off_rounded, size: 38, color: Color(0xFF8A96A5)),
                              SizedBox(height: 10),
                              Text('Todavía no tienes tarjetas', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF26364B))),
                              SizedBox(height: 5),
                              Text('Pulsa “Añadir tarjeta” para guardar la primera.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF8793A2), fontSize: 12)),
                            ]),
                          ),
                        )
                      : SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final card = shown[index];
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: .92, end: 1),
                      duration: Duration(milliseconds: 380 + (index * 90)),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value.clamp(0.0, 1.0).toDouble(),
                        child: Transform.translate(offset: Offset(0, 18 * (1 - value)), child: child),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: _BankCard(card: card, onTap: () => openCard(card)),
                      ),
                    );
                  },
                  childCount: shown.length,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loadingCards ? null : _addCard,
        backgroundColor: const Color(0xFF10253D),
        foregroundColor: Colors.white,
        elevation: 5,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Añadir tarjeta', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: const Color(0xFF10253D),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(color: selected ? Colors.white : const Color(0xFF637186), fontWeight: FontWeight.w700, fontSize: 12),
      side: BorderSide(color: selected ? const Color(0xFF10253D) : const Color(0xFFE7EBF0)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );
}

class _BankCard extends StatelessWidget {
  const _BankCard({required this.card, required this.onTap});
  final BankCardData card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: Ink(
        height: 190,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [card.start, card.end]),
          borderRadius: BorderRadius.circular(23),
          boxShadow: [BoxShadow(color: card.start.withOpacity(.22), blurRadius: 18, offset: const Offset(0, 9))],
        ),
        child: Stack(
          children: [
            Positioned(right: -32, top: -45, child: _Orb(size: 170, color: Colors.white.withOpacity(.07))),
            Positioned(right: 58, bottom: -88, child: _Orb(size: 180, color: Colors.white.withOpacity(.06))),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 19, 21, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_rounded, color: Colors.white, size: 21),
                      const SizedBox(width: 8),
                      Expanded(child: Text(card.bank, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1.1, fontSize: 12))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white.withOpacity(.18))),
                        child: Text(card.currency, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Icon(Icons.contactless_rounded, color: Colors.white70, size: 24),
                  const SizedBox(height: 8),
                  Text(card.displayNumber, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: 1.2, fontFeatures: [])),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(card.owner, style: const TextStyle(color: Colors.white70, fontSize: 9, letterSpacing: 1.1)),
                          const SizedBox(height: 4),
                          Text(card.product.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .8)),
                        ]),
                      ),
                      const Icon(Icons.wifi_tethering_rounded, color: Colors.white70, size: 24),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 28)),
  );
}

class CardActionsSheet extends StatelessWidget {
  const CardActionsSheet({super.key, required this.card, this.onEdit, this.onDelete});
  final BankCardData card;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final cleanNumber = card.number.replaceAll(' ', '');
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 38, height: 4, decoration: BoxDecoration(color: const Color(0xFFDCE2E9), borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 19),
            Row(
              children: [
                Expanded(child: Text(card.bank, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF10253D)))),
                Text(card.currency, style: const TextStyle(color: Color(0xFF0C9284), fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 7),
            Text(card.number, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: Color(0xFF26364B))),
            const SizedBox(height: 5),
            Text('${card.owner}  •  Móvil: ${card.phone}', style: const TextStyle(fontSize: 12, color: Color(0xFF7B8798))),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(child: _ActionTile(
                  icon: Icons.copy_rounded,
                  label: 'Copiar número',
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: cleanNumber));
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Número copiado correctamente')));
                    }
                  },
                )),
                const SizedBox(width: 10),
                Expanded(child: _ActionTile(
                  icon: Icons.share_rounded,
                  label: 'Compartir',
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Compartir datos bancarios'),
                        content: const Text('Vas a compartir el número de tarjeta, titular y teléfono asociado. ¿Deseas continuar?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Compartir'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await Share.share(
                        'Tarjeta ${card.bank} (${card.currency})\nNúmero: $cleanNumber\nMóvil: ${card.phone}\nTitular: ${card.owner}',
                      );
                    }
                  },
                )),
              ],
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.qr_code_2_rounded,
              label: 'Código QR para Transfermóvil',
              subtitle: 'Genera el QR de transferencia como en tu app anterior',
              onTap: () {
                final transferPayload =
                    'TRANSFERMOVIL_ETECSA,TRANSFERENCIA,$cleanNumber,';
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F5F2),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Icon(
                              Icons.qr_code_2_rounded,
                              color: Color(0xFF087F75),
                              size: 31,
                            ),
                          ),
                          const SizedBox(height: 13),
                          const Text(
                            'TRANSFERMÓVIL',
                            style: TextStyle(
                              color: Color(0xFF10253D),
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Escanea desde la opción Transferencia',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF7B8798),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFE8EDF2),
                              ),
                            ),
                            child: QrImageView(
                              data: transferPayload,
                              version: QrVersions.auto,
                              size: 230,
                              backgroundColor: Colors.white,
                              errorCorrectionLevel: QrErrorCorrectLevel.M,
                            ),
                          ),
                          const SizedBox(height: 17),
                          const Text(
                            'Número de tarjeta',
                            style: TextStyle(
                              color: Color(0xFF8994A3),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            cleanNumber,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF26364B),
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Formato QR pendiente de validar con una lectura real de Transfermóvil. No lo uses como comprobante de compatibilidad.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF929CAB),
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 17),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF10253D),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Cerrar'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            if (onEdit != null)
              _ActionTile(
                icon: Icons.edit_rounded,
                label: 'Editar tarjeta',
                onTap: () {
                  Navigator.pop(context);
                  onEdit!();
                },
              ),
            if (onDelete != null) ...[
              const SizedBox(height: 8),
              _ActionTile(
                icon: Icons.delete_outline_rounded,
                label: 'Eliminar tarjeta',
                onTap: () {
                  Navigator.pop(context);
                  onDelete!();
                },
              ),
            ],
            const SizedBox(height: 12),
            const Text('Comparte estos datos solo con personas de confianza.', style: TextStyle(fontSize: 11, color: Color(0xFF9AA4B2))),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.onTap, this.subtitle});
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF3F6F9),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF138E85), size: 21),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF26364B), fontSize: 12)),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(subtitle!, style: const TextStyle(color: Color(0xFF8A96A5), fontSize: 10)),
              ],
            ])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA4B2)),
          ],
        ),
      ),
    ),
  );
}


class CardsHomePage extends StatefulWidget {
  const CardsHomePage({super.key});

  @override
  State<CardsHomePage> createState() => _CardsHomePageState();
}

class _CardsHomePageState extends State<CardsHomePage> {
  final PageController _pages = PageController();
  int _index = 0;

  static const _titles = ['Tarjetas', 'Identidad', 'Salud', 'Conducción'];
  static const _icons = [
    Icons.credit_card_rounded,
    Icons.badge_rounded,
    Icons.health_and_safety_rounded,
    Icons.directions_car_rounded,
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    setState(() => _index = index);
    _pages.animateToPage(index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageView(
          controller: _pages,
          physics: const BouncingScrollPhysics(),
          onPageChanged: (index) => setState(() => _index = index),
          children: const [
            BankCardsView(),
            IdentityCardPage(),
            PersonalDocumentPage(type: 'health'),
            PersonalDocumentPage(type: 'driving'),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(
            color: const Color(0xFF10253D).withOpacity(.07),
            blurRadius: 18,
            offset: const Offset(0, -5),
          )],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: List.generate(4, (i) {
              final active = _index == i;
              return Expanded(
                child: InkWell(
                  onTap: () => _goTo(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFFE5F5F2) : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_icons[i],
                            color: active ? const Color(0xFF087F75) : const Color(0xFF8995A4),
                            size: 22),
                        ),
                        const SizedBox(height: 3),
                        Text(_titles[i],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                            color: active ? const Color(0xFF10253D) : const Color(0xFF8995A4),
                          )),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _storage = const FlutterSecureStorage();
  final _password = TextEditingController();
  String? _savedHash;
  bool _loading = true;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkProtection();
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _checkProtection() async {
    final hash = await _storage.read(key: 'guardatos_password_hash');
    if (!mounted) return;
    setState(() {
      _savedHash = hash;
      _loading = false;
    });
  }

  void _unlock() {
    final entered = sha256.convert(_password.text.trim().codeUnits).toString();
    if (entered == _savedHash) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const CardsHomePage()),
      );
    } else {
      setState(() => _error = 'La contraseña no es correcta.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_savedHash == null) return const CardsHomePage();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF19B7A5), Color(0xFF087F88)]),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: const Icon(Icons.shield_rounded, color: Colors.white, size: 43),
                ),
                const SizedBox(height: 22),
                const Text('GuarDatos', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF101A2C))),
                const SizedBox(height: 7),
                const Text('Introduce tu contraseña para continuar.', style: TextStyle(color: Color(0xFF7B8798))),
                const SizedBox(height: 28),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  onSubmitted: (_) => _unlock(),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_rounded),
                    errorText: _error,
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _unlock,
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10253D), foregroundColor: Colors.white),
                    child: const Text('Desbloquear'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentShortcut extends StatelessWidget {
  const _DocumentShortcut({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: const Color(0xFFE6F4F2), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: const Color(0xFF138E85), size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFF10253D), fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Color(0xFF8491A2), fontSize: 11)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF8995A4)),
        ]),
      ),
    ),
  );
}
