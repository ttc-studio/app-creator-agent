import 'dart:convert'; // Import for json.decode/encode
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import 'package:subscription_tracker/models/subscription.dart';
import 'package:subscription_tracker/utils/subscription_manager.dart';
import 'package:subscription_tracker/widgets/ad_banner.dart';
import 'package:subscription_tracker/main.dart'; // For AppLocalizations

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Subscription> _subscriptions = [];
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _loadSubscriptions();
  }

  Future<void> _loadSubscriptions() async {
    final List<Subscription> subscriptions =
        await _subscriptionManager.loadSubscriptions();
    setState(() {
      _subscriptions = subscriptions.where((sub) => sub.status == SubscriptionStatus.active).toList();
      _subscriptions.sort((a, b) => a.nextRenewalDate.compareTo(b.nextRenewalDate));
    });
  }

  Future<void> _deleteSubscription(String id) async {
    await _subscriptionManager.deleteSubscription(id);
    _loadSubscriptions(); // Reload after deletion
  }

  Future<void> _showDeleteConfirmationDialog(
      BuildContext context, Subscription subscription) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap button!
      builder: (BuildContext dialogContext) {
        final localizations = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(localizations.confirmDelete),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(localizations.deleteMessage(subscription.name)),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                _deleteSubscription(subscription.id);
                Navigator.of(dialogContext).pop();
              },
              child: Text(localizations.delete),
            ),
          ],
        );
      },
    );
  }

  Color _getRenewalDateColor(DateTime renewalDate) {
    final now = DateTime.now();
    final diff = renewalDate.difference(now);
    if (diff.isNegative) {
      return Colors.red; // Overdue
    } else if (diff.inDays <= 7) {
      return Colors.orange; // Due soon (within 7 days)
    }
    return Colors.green; // Active
  }

  String _getRenewalStatusText(BuildContext context, DateTime renewalDate) {
    final localizations = AppLocalizations.of(context);
    final now = DateTime.now();
    final diff = renewalDate.difference(now);
    if (diff.isNegative) {
      return localizations.overdue;
    } else if (diff.inDays == 0) {
      return localizations.today;
    } else {
      return localizations.daysLeft(diff.inDays + 1); // +1 because diff.inDays truncates
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.homeTitle),
        actions: [
          // New: Reminders Screen
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {
              Navigator.pushNamed(context, '/reminders');
            },
            tooltip: localizations.subscriptionRemindersTitle,
          ),
          IconButton(
            icon: const Icon(Icons.archive_outlined), // New: Archived Subscriptions
            onPressed: () {
              Navigator.pushNamed(context, '/archived');
            },
            tooltip: localizations.archivedSubscriptionsTitle,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.pushNamed(context, '/statistics');
            },
            tooltip: localizations.statistics,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.pushNamed(context, '/settings');
            },
            tooltip: localizations.settings,
          ),
        ],
      ),
      body: _subscriptions.isEmpty
          ? Center(
              child: Text(
                localizations.noSubscriptionsYet,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: _subscriptions.length,
              itemBuilder: (context, index) {
                final subscription = _subscriptions[index];
                final renewalColor = _getRenewalDateColor(subscription.nextRenewalDate);
                final renewalStatusText = _getRenewalStatusText(context, subscription.nextRenewalDate);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.payments, color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ),
                    title: Text(
                      subscription.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${localizations.currencySymbol}${subscription.cost.toStringAsFixed(2)} '
                          '(${subscription.cycle == BillingCycle.monthly ? localizations.monthly : localizations.yearly})',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '${localizations.nextRenewalDate}: ',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              localizations.date(subscription.nextRenewalDate),
                              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                                color: renewalColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: renewalColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                renewalStatusText,
                                style: Theme.of(context).textTheme.bodySmall!.copyWith(color: renewalColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        // Navigate to detail or show options
                        Navigator.pushNamed(
                          context,
                          '/detail',
                          arguments: subscription,
                        ).then((_) => _loadSubscriptions()); // Refresh on return
                      },
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/add_edit',
                        arguments: subscription,
                      ).then((_) => _loadSubscriptions()); // Refresh on return
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/add_edit')
              .then((_) => _loadSubscriptions()); // Refresh on return
        },
        icon: const Icon(Icons.add),
        label: Text(localizations.addSubscription),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: const SafeArea(
        child: AdBanner(), // AdMob banner at the bottom
      ),
    );
  }
}