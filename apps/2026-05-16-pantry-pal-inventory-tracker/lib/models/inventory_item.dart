import 'package:flutter/material.dart';

class InventoryItem {
  String id;
  String name;
  int quantity;
  DateTime? expiryDate;
  String storageLocation; // e.g., '냉장고', '냉동실', '선반'
  String? barcode;

  InventoryItem({
    required this.id,
    required this.name,
    this.quantity = 1,
    this.expiryDate,
    this.storageLocation = '선반',
    this.barcode,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'expiryDate': expiryDate?.toIso8601String(),
        'storageLocation': storageLocation,
        'barcode': barcode,
      };

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: json['quantity'] as int,
        expiryDate: json['expiryDate'] != null
            ? DateTime.parse(json['expiryDate'] as String)
            : null,
        storageLocation: json['storageLocation'] as String,
        barcode: json['barcode'] as String?,
      );
}