import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:subscription_tracker/models/subscription.dart';
import 'package:subscription_tracker/utils/subscription_manager.dart';
import 'package:subscription_tracker/widgets/ad_banner.dart';
import 'package:subscription_tracker/main.dart'; // For AppLocalizations

class SubscriptionRemindersScreen extends StatefulWidget {
  const SubscriptionRemindersScreen({super.key});

  @override
  State<SubscriptionRemindersScreen> createState() => _SubscriptionRemindersScreenState();
}

class _SubscriptionRemindersScreenState extends State<SubscriptionRemindersScreen> {
  List<Subscription> _upcomingReminders = [];
  final SubscriptionManager _subscriptionManager = SubscriptionManager();

  @override
  void initState() {
    super.initState();
    _loadUpcomingReminders();
  }

  Future<void> _loadUpcomingReminders() async {
    final List<Subscription> allSubscriptions = await _subscriptionManager.loadSubscriptions();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    setState(() {
      _upcomingReminders = allSubscriptions
          .where((sub) => sub.status == SubscriptionStatus.active)
          .where((sub) {
            final renewalDate = DateTime(sub.nextRenewalDate.year, sub.nextRenewalDate.month, sub.nextRenewalDate.day);
            final diff = renewalDate.difference(today);
            return diff.inDays >= 0 && diff.inDays <= sub.reminderDaysBefore;
          })
          .toList();
      _upcomingReminders.sort((a, b) => a.nextRenewalDate.compareTo(b.nextRenewalDate));
    });
  }

  String _getReminderStatusText(BuildContext context, Subscription subscription) {
    final localizations = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final renewalDate = DateTime(subscription.nextRenewalDate.year, subscription.nextRenewalDate.month, subscription.nextRenewalDate.day);
    final diff = renewalDate.difference(today);

    if (diff.inDays == 0) {
      return localizations.reminderDueToday;
    } else {
      return localizations.reminderDueInDays(diff.inDays);
    }
  }

  Color _getReminderColor(Subscription subscription) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final renewalDate = DateTime(subscription.nextRenewalDate.year, subscription.nextRenewalDate.month, subscription.nextRenewalDate.day);
    final diff = renewalDate.difference(today);

    if (diff.inDays <= 0) { // Reminder is for today or overdue
      return Colors.red;
    } else if (diff.inDays <= 3) { // 1-3 days away
      return Colors.orange;
    }
    return Colors.green; // Further away within reminder period
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.subscriptionRemindersTitle),
      ),
      body: _upcomingReminders.isEmpty
          ? Center(
              child: Text(
                localizations.noUpcomingReminders,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              itemCount: _upcomingReminders.length,
              itemBuilder: (context, index) {
                final subscription = _upcomingReminders[index];
                final reminderText = _getReminderStatusText(context, subscription);
                final reminderColor = _getReminderColor(subscription);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.alarm_on, color: Theme.of(context).colorScheme.onPrimaryContainer),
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
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: reminderColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            reminderText,
                            style: Theme.of(context).textTheme.bodySmall!.copyWith(color: reminderColor),
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/detail',
                        arguments: subscription,
                      ).then((_) => _loadUpcomingReminders()); // Refresh on return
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