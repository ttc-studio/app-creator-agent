import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';

class ItemDetailScreen extends StatefulWidget {
  final InventoryItem item;
  final bool isNew;

  const ItemDetailScreen({super.key, required this.item, this.isNew = false});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late int _quantity;
  late DateTime? _expiryDate;
  late String _storageLocation;
  late TextEditingController _nameController;
  late TextEditingController _quantityController;

  final List<String> _storageLocations = ['냉장고', '냉동실', '선반', '기타'];

  @override
  void initState() {
    super.initState();
    _name = widget.item.name;
    _quantity = widget.item.quantity;
    _expiryDate = widget.item.expiryDate;
    _storageLocation = widget.item.storageLocation;

    _nameController = TextEditingController(text: _name);
    _quantityController = TextEditingController(text: _quantity.toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _expiryDate) {
      setState(() {
        _expiryDate = picked;
      });
    }
  }

  void _saveItem() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final newItem = InventoryItem(
        id: widget.item.id,
        name: _name,
        quantity: _quantity,
        expiryDate: _expiryDate,
        storageLocation: _storageLocation,
        barcode: widget.item.barcode, // Barcode not implemented in this version
      );

      final inventoryService =
          Provider.of<InventoryService>(context, listen: false);
      if (widget.isNew) {
        inventoryService.addItem(newItem);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('${newItem.name} added. / ${newItem.name} 추가되었습니다.')),
        );
      } else {
        inventoryService.updateItem(newItem);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  '${newItem.name} updated. / ${newItem.name} 업데이트되었습니다.')),
        );
      }
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew
            ? 'Add Item / 품목 추가'
            : 'Edit Item / 품목 편집'),
        actions: [
          if (!widget.isNew)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                _showDeleteItemDialog(context, widget.item);
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: <Widget>[
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Item Name / 품목 이름',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.shopping_bag_outlined),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an item name. / 품목 이름을 입력해주세요.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _name = value!;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantityController,
                decoration: const InputDecoration(
                  labelText: 'Quantity / 수량',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.onetwothree),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a quantity. / 수량을 입력해주세요.';
                  }
                  if (int.tryParse(value) == null || int.parse(value) <= 0) {
                    return 'Please enter a valid number. / 유효한 숫자를 입력해주세요.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _quantity = int.parse(value!);
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  _expiryDate == null
                      ? 'No Expiry Date / 유통기한 없음'
                      : 'Expiry Date: ${_expiryDate!.toLocal().toIso8601String().split('T')[0]}',
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 8),
              Center(
                child: FilledButton.tonal(
                  onPressed: () => setState(() => _expiryDate = null),
                  child: const Text('Clear Expiry Date / 유통기한 지우기'),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _storageLocation,
                decoration: const InputDecoration(
                  labelText: 'Storage Location / 보관 위치',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                items: _storageLocations.map((String location) {
                  return DropdownMenuItem<String>(
                    value: location,
                    child: Text(
                      location == '냉장고'
                          ? 'Refrigerator / 냉장고'
                          : location == '냉동실'
                              ? 'Freezer / 냉동실'
                              : location == '선반'
                                  ? 'Pantry / 선반'
                                  : 'Other / 기타',
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _storageLocation = newValue!;
                  });
                },
                onSaved: (value) {
                  _storageLocation = value!;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _saveItem,
                icon: const Icon(Icons.save),
                label: Text(widget.isNew ? 'Add Item / 품목 추가' : 'Save Changes / 변경 사항 저장'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50), // full width button
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteItemDialog(BuildContext context, InventoryItem item) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete Item / 품목 삭제'),
          content: Text(
              'Are you sure you want to delete "${item.name}"?\n"${item.name}"을(를) 정말 삭제하시겠습니까?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel / 취소'),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Close dialog
              },
            ),
            FilledButton(
              onPressed: () {
                Provider.of<InventoryService>(context, listen: false)
                    .deleteItem(item.id);
                Navigator.of(dialogContext).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to list screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          '${item.name} deleted. / ${item.name} 삭제되었습니다.')),
                );
              },
              child: const Text('Delete / 삭제'),
            ),
          ],
        );
      },
    );
  }
}