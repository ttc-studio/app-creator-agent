import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';

class RecipeSuggestionsScreen extends StatelessWidget {
  const RecipeSuggestionsScreen({super.key});

  // This is a placeholder for actual recipe logic.
  // In a real app, this would involve API calls or a local database.
  List<String> _getMockRecipeSuggestions(List<InventoryItem> items) {
    if (items.isEmpty) {
      return [];
    }
    final itemNames = items.map((e) => e.name.toLowerCase()).toList();

    List<String> suggestions = [];

    if (itemNames.any((name) => name.contains('계란') || name.contains('egg')) &&
        itemNames.any((name) => name.contains('빵') || name.contains('bread'))) {
      suggestions.add('French Toast (프렌치 토스트)');
    }
    if (itemNames.any((name) => name.contains('쌀') || name.contains('rice')) &&
        itemNames.any((name) => name.contains('김치') || name.contains('kimchi'))) {
      suggestions.add('Kimchi Fried Rice (김치볶음밥)');
    }
    if (itemNames.any((name) => name.contains('파스타') || name.contains('pasta')) &&
        itemNames.any((name) => name.contains('토마토') || name.contains('tomato'))) {
      suggestions.add('Tomato Pasta (토마토 파스타)');
    }
    if (itemNames.any((name) => name.contains('감자') || name.contains('potato')) &&
        itemNames.any((name) => name.contains('치즈') || name.contains('cheese'))) {
      suggestions.add('Cheesy Potato Gratin (치즈 감자 그라탕)');
    }
    if (itemNames.any((name) => name.contains('닭') || name.contains('chicken')) &&
        itemNames.any((name) => name.contains('야채') || name.contains('vegetable'))) {
      suggestions.add('Chicken Stir-fry (닭고기 야채 볶음)');
    }

    if (suggestions.isEmpty) {
      suggestions.add('Consider searching online with your ingredients! (보유 재료로 온라인 검색을 시도해보세요!)');
    }

    return suggestions;
  }

  @override
  Widget build(BuildContext context) {
    final inventoryService = Provider.of<InventoryService>(context);
    final availableItems = inventoryService.items;
    final recipeSuggestions = _getMockRecipeSuggestions(availableItems);

    if (availableItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.food_bank_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Add items to your inventory to get recipe suggestions!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '재고에 품목을 추가하여 레시피 추천을 받아보세요!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Current Pantry Ingredients:',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '현재 팬트리 재료:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            children: availableItems
                .map((item) => Chip(
                      label: Text('${item.name} (${item.quantity})'),
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      labelStyle: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ))
                .toList(),
          ),
          const Divider(height: 32),
          Text(
            'Recipe Suggestions Based on Your Ingredients:',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '보유 재료 기반 레시피 추천:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (recipeSuggestions.isEmpty || (recipeSuggestions.length == 1 && recipeSuggestions.first.contains('Consider searching online')))
            Column(
              children: [
                const SizedBox(height: 16),
                const Icon(Icons.search_off, size: 60, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'No specific recipe suggestions found with current ingredients.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '현재 재료로는 특별한 레시피를 찾지 못했습니다.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Try adding more items or searching online!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '더 많은 품목을 추가하거나 온라인에서 검색해보세요!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: recipeSuggestions
                  .map(
                    (recipe) => Card(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      child: ListTile(
                        leading: const Icon(Icons.restaurant_menu),
                        title: Text(recipe),
                        onTap: () {
                          // In a real app, this would navigate to a recipe detail page
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Searching for $recipe... / $recipe 검색 중...')),
                          );
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (recipeSuggestions.length == 1 && recipeSuggestions.first.contains('Consider searching online'))
            Card(
              margin: const EdgeInsets.symmetric(vertical: 4.0),
              child: ListTile(
                leading: const Icon(Icons.search),
                title: Text(recipeSuggestions.first),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Opening web browser for ingredient search...')),
                  );
                  // Implement actual web search opening here, e.g., using url_launcher
                },
              ),
            ),
        ],
      ),
    );
  }
}