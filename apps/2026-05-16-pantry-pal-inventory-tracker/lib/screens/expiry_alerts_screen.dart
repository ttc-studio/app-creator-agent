import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';
import 'item_detail_screen.dart';

class ExpiryAlertsScreen extends StatelessWidget {
  const ExpiryAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final inventoryService = Provider.of<InventoryService>(context);
    final expiringItems =
        inventoryService.getExpiredOrExpiringSoonItems(days: 7);

    if (expiringItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            Text(
              'No items expiring soon! Good job!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '유통기한 임박 품목이 없습니다! 잘 관리하고 계세요!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final sortedExpiringItems = List<InventoryItem>.from(expiringItems)
      ..sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));

    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: sortedExpiringItems.length,
      itemBuilder: (context, index) {
        final item = sortedExpiringItems[index];
        final daysUntilExpiry =
            item.expiryDate!.difference(DateTime.now()).inDays;
        final bool isExpired = daysUntilExpiry < 0;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4.0),
          color: isExpired
              ? Theme.of(context).colorScheme.errorContainer
              : Theme.of(context).colorScheme.tertiaryContainer,
          child: ListTile(
            leading: Icon(
              isExpired ? Icons.warning : Icons.notification_important_outlined,
              color: isExpired
                  ? Theme.of(context).colorScheme.onErrorContainer
                  : Theme.of(context).colorScheme.onTertiaryContainer,
            ),
            title: Text(
              item.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isExpired
                    ? Theme.of(context).colorScheme.onErrorContainer
                    : Theme.of(context).colorScheme.onTertiaryContainer,
                decoration: isExpired ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(
              isExpired
                  ? 'EXPIRED! (${item.expiryDate!.toLocal().toIso8601String().split('T')[0]}) / 만료됨! (${item.expiryDate!.toLocal().toIso8601String().split('T')[0]})'
                  : 'Expires in $daysUntilExpiry days (${item.expiryDate!.toLocal().toIso8601String().split('T')[0]}) / $daysUntilExpiry일 후 만료 (${item.expiryDate!.toLocal().toIso8601String().split('T')[0]})',
              style: TextStyle(
                color: isExpired
                    ? Theme.of(context).colorScheme.onErrorContainer
                    : Theme.of(context).colorScheme.onTertiaryContainer,
              ),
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
          ),
        );
      },
    );
  }
}