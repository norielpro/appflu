import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'bank_card_model.dart';

class BankCardFormPage extends StatefulWidget {
  const BankCardFormPage({super.key, this.card});
  final BankCardData? card;

  @override
  State<BankCardFormPage> createState() => _BankCardFormPageState();
}

class _BankCardFormPageState extends State<BankCardFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _owner;
  late final TextEditingController _phone;
  late String _bank;
  late String _product;
  late String _currency;

  static const _banks = ['BANDEC', 'BPA', 'Banco Metropolitano'];
  static const _products = ['Tarjeta magnética', 'Clásica', 'Tropical'];

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    _number = TextEditingController(text: card?.number ?? '');
    _owner = TextEditingController(text: card?.owner ?? '');
    _phone = TextEditingController(text: card?.phone ?? '');
    _bank = card?.bank ?? _banks.first;
    _product = card?.product ?? _products.first;
    _currency = card?.currency ?? 'CUP';
  }

  @override
  void dispose() {
    _number.dispose();
    _owner.dispose();
    _phone.dispose();
    super.dispose();
  }

  Color get _accent {
    switch (_bank) {
      case 'BANDEC': return const Color(0xFF9B2442);
      case 'BPA': return const Color(0xFF075C4D);
      default: return const Color(0xFFB94E16);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: _accent),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE7EBF0))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: _accent, width: 1.5)),
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final card = BankCardData(
      id: widget.card?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      bank: _bank,
      product: _product,
      currency: _currency,
      number: _number.text.replaceAll(RegExp(r'\s'), ''),
      owner: _owner.text.trim().toUpperCase(),
      phone: _phone.text.trim(),
    );
    Navigator.pop(context, card);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.card != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar tarjeta' : 'Añadir tarjeta', style: const TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_accent, _accent.withOpacity(.72)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  const Icon(Icons.credit_card_rounded, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_bank, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    const SizedBox(height: 4),
                    Text('Completa los datos de tu tarjeta', style: TextStyle(color: Colors.white.withOpacity(.85), fontSize: 12)),
                  ])),
                ]),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                value: _bank,
                decoration: _decoration('Banco', Icons.account_balance_rounded),
                items: _banks.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => _bank = v ?? _bank),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _product,
                decoration: _decoration('Tipo de tarjeta', Icons.credit_card_rounded),
                items: _products.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() {
                  _product = v ?? _product;
                  if (_product == 'Clásica' || _product == 'Tropical') _currency = 'USD';
                }),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _currency,
                decoration: _decoration('Moneda', Icons.payments_rounded),
                items: ( _product == 'Tarjeta magnética' ? ['CUP', 'MLC', 'USD'] : ['USD'])
                    .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (_product == 'Tarjeta magnética') ? (v) => setState(() => _currency = v ?? _currency) : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
                decoration: _decoration('Número de tarjeta (16 dígitos)', Icons.numbers_rounded),
                validator: (v) => (v ?? '').length == 16 ? null : 'Debe contener exactamente 16 dígitos.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _owner,
                textCapitalization: TextCapitalization.characters,
                decoration: _decoration('Titular / cliente', Icons.person_rounded),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre del titular.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ -]')), LengthLimitingTextInputFormatter(20)],
                decoration: _decoration('Teléfono asociado', Icons.phone_rounded),
                validator: (v) => (v ?? '').trim().length < 6 ? 'Escribe un teléfono válido.' : null,
              ),
              const SizedBox(height: 25),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(isEditing ? 'Guardar cambios' : 'Guardar tarjeta'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF10253D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('No guardes PIN, CVV ni contraseñas bancarias en esta aplicación.', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
