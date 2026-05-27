import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:subscription_tracker/models/subscription.dart';
import 'package:subscription_tracker/utils/subscription_manager.dart';
import 'package:subscription_tracker/widgets/ad_banner.dart';
import 'package:subscription_tracker/main.dart'; // For AppLocalizations

class ArchivedSubscriptionsScreen extends StatefulWidget {
  const ArchivedSubscriptionsScreen({super.key});

  @override
  State<ArchivedSubscriptionsScreen> createState() => _ArchivedSubscriptionsScreenState();
}

class _ArchivedSubscriptionsScreenState extends State<ArchivedSubscriptionsScreen> {
  List<Subscription> _archivedSubscriptions = [];
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _loadArchivedSubscriptions();
  }

  Future<void> _loadArchivedSubscriptions() async {
    final List<Subscription> allSubscriptions = await _subscriptionManager.loadSubscriptions();
    setState(() {
      _archivedSubscriptions = allSubscriptions
          .where((sub) => sub.status == SubscriptionStatus.canceled || sub.status == SubscriptionStatus.paused)
          .toList();
      _archivedSubscriptions.sort((a, b) => a.nextRenewalDate.compareTo(b.nextRenewalDate));
    });
  }

  Color _getStatusColor(SubscriptionStatus status) {
    switch (status) {
      case SubscriptionStatus.canceled: return Colors.red;
      case SubscriptionStatus.paused: return Colors.orange;
      case SubscriptionStatus.active: return Colors.green; // Should not appear here, but for completeness
    }
  }

  String _getStatusText(BuildContext context, SubscriptionStatus status) {
    final localizations = AppLocalizations.of(context);
    switch (status) {
      case SubscriptionStatus.active: return localizations.active;
      case SubscriptionStatus.canceled: return localizations.canceled;
      case SubscriptionStatus.paused: return localizations.paused;
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.archivedSubscriptionsTitle),
      ),
      body: _archivedSubscriptions.isEmpty
          ? Center(
              child: Text(
                localizations.noArchivedSubscriptions,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: _archivedSubscriptions.length,
              itemBuilder: (context, index) {
                final subscription = _archivedSubscriptions[index];
                final statusColor = _getStatusColor(subscription.status);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: statusColor.withOpacity(0.2),
                      child: Icon(
                        subscription.status == SubscriptionStatus.canceled
                            ? Icons.cancel_outlined
                            : Icons.pause_circle_outline,
                        color: statusColor,
                      ),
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
                              '${localizations.status}: ',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              _getStatusText(context, subscription.status),
                              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/detail',
                        arguments: subscription,
                      ).then((_) => _loadArchivedSubscriptions()); // Refresh on return
                    },
                  ),
                );
              },
            ),
      bottomNavigationBar: const SafeArea(
        child: AdBanner(),
      ),
    );
  }
}