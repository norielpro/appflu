import 'package:flutter/material.dart';

class BankCardData {
  const BankCardData({
    required this.id,
    required this.bank,
    required this.product,
    required this.currency,
    required this.number,
    required this.owner,
    required this.phone,
  });

  final String id;
  final String bank;
  final String product;
  final String currency;
  final String number;
  final String owner;
  final String phone;

  Color get start {
    switch (bank) {
      case 'BANDEC': return const Color(0xFF8F1838);
      case 'BPA': return const Color(0xFF075C4D);
      default: return const Color(0xFFB94E16);
    }
  }

  Color get end {
    switch (bank) {
      case 'BANDEC': return const Color(0xFFD34B62);
      case 'BPA': return const Color(0xFF25A58A);
      default: return const Color(0xFFE58A45);
    }
  }

  String get displayNumber => number.replaceAllMapped(
    RegExp(r'.{4}'), (match) => (match.group(0) ?? '') + ' ',
  ).trim();
  Map<String, dynamic> toJson() => {
    'id': id, 'bank': bank, 'product': product, 'currency': currency,
    'number': number, 'owner': owner, 'phone': phone,
  };

  factory BankCardData.fromJson(Map<String, dynamic> json) => BankCardData(
    id: (json['id'] ?? '').toString(),
    bank: (json['bank'] ?? 'BANDEC').toString(),
    product: (json['product'] ?? 'Tarjeta magnética').toString(),
    currency: (json['currency'] ?? 'CUP').toString(),
    number: (json['number'] ?? '').toString(),
    owner: (json['owner'] ?? '').toString(),
    phone: (json['phone'] ?? '').toString(),
  );
}
