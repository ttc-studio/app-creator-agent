import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';
import 'item_detail_screen.dart';

class InventoryListScreen extends StatelessWidget {
  const InventoryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final inventoryService = Provider.of<InventoryService>(context);

    if (inventoryService.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No items in your pantry.\nStart by adding new items!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '재고가 없습니다.\n새 품목을 추가하여 시작하세요!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final sortedItems = List<InventoryItem>.from(inventoryService.items)
      ..sort((a, b) {
        if (a.expiryDate == null && b.expiryDate == null) return 0;
        if (a.expiryDate == null) return 1;
        if (b.expiryDate == null) return -1;
        return a.expiryDate!.compareTo(b.expiryDate!);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: sortedItems.length,
      itemBuilder: (context, index) {
        final item = sortedItems[index];
        final bool isExpiringSoon = item.expiryDate != null &&
            item.expiryDate!.difference(DateTime.now()).inDays <= 7 &&
            item.expiryDate!.difference(DateTime.now()).inDays >= 0;
        final bool isExpired = item.expiryDate != null &&
            item.expiryDate!.isBefore(DateTime.now());

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4.0),
          color: isExpired
              ? Theme.of(context).colorScheme.errorContainer
              : isExpiringSoon
                  ? Theme.of(context).colorScheme.tertiaryContainer
                  : Theme.of(context).colorScheme.surfaceVariant,
          child: ListTile(
            leading: Icon(
              item.storageLocation == '냉장고'
                  ? Icons.kitchen
                  : item.storageLocation == '냉동실'
                      ? Icons.ac_unit
                      : Icons.shelves,
              color: isExpired
                  ? Theme.of(context).colorScheme.onErrorContainer
                  : isExpiringSoon
                      ? Theme.of(context).colorScheme.onTertiaryContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            title: Text(
              item.name,
              style: TextStyle(
                decoration: isExpired ? TextDecoration.lineThrough : null,
                fontWeight: FontWeight.bold,
                color: isExpired
                    ? Theme.of(context).colorScheme.onErrorContainer
                    : isExpiringSoon
                        ? Theme.of(context).colorScheme.onTertiaryContainer
                        : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Quantity: ${item.quantity} / 수량: ${item.quantity}',
                    style: TextStyle(
                      color: isExpired
                          ? Theme.of(context).colorScheme.onErrorContainer
                          : isExpiringSoon
                              ? Theme.of(context).colorScheme.onTertiaryContainer
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (item.expiryDate != null)
                  Text(
                    'Expiry: ${item.expiryDate!.toLocal().toIso8601String().split('T')[0]} / 유통기한: ${item.expiryDate!.toLocal().toIso8601String().split('T')[0]}',
                    style: TextStyle(
                      color: isExpired
                          ? Theme.of(context).colorScheme.onErrorContainer
                          : isExpiringSoon
                              ? Theme.of(context).colorScheme.onTertiaryContainer
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: isExpiringSoon || isExpired ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                Text(
                  'Location: ${item.storageLocation} / 보관위치: ${item.storageLocation}',
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: isExpired
                          ? Theme.of(context).colorScheme.onErrorContainer
                          : isExpiringSoon
                              ? Theme.of(context).colorScheme.onTertiaryContainer
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ItemDetailScreen(item: item),
                  ),
                );
              },
            ),
            onLongPress: () {
              _showDeleteItemDialog(context, item);
            },
          ),
        );
      },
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
                Navigator.of(dialogContext).pop();
              },
            ),
            FilledButton(
              onPressed: () {
                Provider.of<InventoryService>(context, listen: false)
                    .deleteItem(item.id);
                Navigator.of(dialogContext).pop();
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