import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/inventory_item.dart';
import '../services/inventory_service.dart';
import '../widgets/ad_banner_widget.dart';
import './inventory_list_screen.dart';
import './expiry_alerts_screen.dart';
import './recipe_suggestions_screen.dart';
import './item_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _widgetOptions = <Widget>[
    InventoryListScreen(),
    ExpiryAlertsScreen(),
    RecipeSuggestionsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final inventoryService = Provider.of<InventoryService>(context);

    if (!inventoryService.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? '팬트리 팔: 재고 목록'
              : _selectedIndex == 1
                  ? '팬트리 팔: 유통기한 알림'
                  : '팬트리 팔: 레시피 추천',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'Pantry Pal: Inventory & Expiry Tracker',
                applicationVersion: '1.0.0',
                applicationLegalese: '© 2023 PantryPal Inc.',
              );
            },
          ),
        ],
      ),
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ItemDetailScreen(
                      item: InventoryItem(
                        id: const Uuid().v4(),
                        name: '',
                        quantity: 1,
                        storageLocation: '선반',
                      ),
                      isNew: true,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Item / 품목 추가'),
            )
          : null,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onItemTapped,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Inventory\n재고',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Expiry\n유통기한',
              ),
              NavigationDestination(
                icon: Icon(Icons.kitchen_outlined),
                selectedIcon: Icon(Icons.kitchen),
                label: 'Recipes\n레시피',
              ),
            ],
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          ),
          const AdBannerWidget(), // AdMob banner at the bottom
        ],
      ),
    );
  }
}