import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/inventory_item.dart';

class InventoryService extends ChangeNotifier {
  static const String _itemsKey = 'inventoryItems';
  List<InventoryItem> _items = [];
  bool _isInitialized = false;

  List<InventoryItem> get items => List.unmodifiable(_items);
  bool get isInitialized => _isInitialized;

  InventoryService() {
    _loadItems();
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String? itemsJsonString = prefs.getString(_itemsKey);
    if (itemsJsonString != null && itemsJsonString.isNotEmpty) {
      try {
        final List<dynamic> decodedList = jsonDecode(itemsJsonString) as List<dynamic>;
        _items = decodedList
            .map((itemMap) => InventoryItem.fromJson(itemMap as Map<String, dynamic>))
            .toList();
      } catch (e) {
        print('Error decoding inventory items from SharedPreferences: $e');
        _items = []; // Clear items if parsing fails
      }
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String itemsJsonString = jsonEncode(_items.map((item) => item.toJson()).toList());
    await prefs.setString(_itemsKey, itemsJsonString);
  }

  void addItem(InventoryItem item) {
    _items.add(item);
    _saveItems();
    notifyListeners();
  }

  void updateItem(InventoryItem updatedItem) {
    final index = _items.indexWhere((item) => item.id == updatedItem.id);
    if (index != -1) {
      _items[index] = updatedItem;
      _saveItems();
      notifyListeners();
    }
  }

  void deleteItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _saveItems();
    notifyListeners();
  }

  List<InventoryItem> getExpiredOrExpiringSoonItems({int days = 7}) {
    final now = DateTime.now();
    return _items.where((item) {
      if (item.expiryDate == null) return false;
      final difference = item.expiryDate!.difference(now).inDays;
      return difference <= days && difference >= 0;
    }).toList();
  }
}