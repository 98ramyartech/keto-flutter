import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';

class AdminSettingsScreen extends StatelessWidget {
  final Map<String, dynamic> strings;
  const AdminSettingsScreen({super.key, required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      children: [
        Text(
          strings['settingsNavbar'] as String? ?? 'Settings',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: KetoTheme.primary,
          ),
        ),
        SizedBox(height: context.rSize(32)),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info),
            title: Text(
              strings['restaurantSettings'] as String? ?? 'Restaurant Settings',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showRestaurantDialog(context, state),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Change history'),
            subtitle: const Text('Recent admin changes (audit log)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAuditLog(context, state),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.download),
            title: Text(strings['exportJSON'] as String? ?? 'Export Data'),
            subtitle: Text(
              strings['exportDesc'] as String? ?? 'Download all data as a file',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _handleExport(context, state),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.upload),
            title: Text(strings['importJSON'] as String? ?? 'Import Data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _handleImport(context, state),
          ),
        ),
      ],
    );
  }

  Future<void> _showAuditLog(BuildContext context, AppState state) async {
    final logs = state.changeLogs;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recent changes'),
        content: SizedBox(
          width: Responsive.dialogWidth(context, 520),
          height: Responsive.dialogHeight(context, 320),
          child: logs.isEmpty
              ? const Center(child: Text('No changes recorded yet'))
              : ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final entry = logs[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        '${entry.action.toUpperCase()} • ${entry.entityType} • ${entry.entityId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        DateTime.fromMillisecondsSinceEpoch(
                          entry.createdAt,
                        ).toString(),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings['close'] as String? ?? 'Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleExport(BuildContext context, AppState state) async {
    final payload = state.exportDataJson();
    await Clipboard.setData(ClipboardData(text: payload));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Backup copied to clipboard')));
  }

  Future<void> _handleImport(BuildContext context, AppState state) async {
    final controller = TextEditingController();
    final clipboard = await Clipboard.getData('text/plain');
    if (clipboard?.text != null && clipboard!.text!.trim().isNotEmpty) {
      controller.text = clipboard.text!;
    }
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings['importJSON'] as String? ?? 'Import Data'),
        content: TextField(
          controller: controller,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'Paste backup JSON here',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings['importJSON'] as String? ?? 'Import'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await state.importDataJson(controller.text);
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Import complete')));
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Invalid backup data')));
      }
    }
    controller.dispose();
  }

  Future<void> _showRestaurantDialog(
    BuildContext context,
    AppState state,
  ) async {
    final info = state.restaurantInfo;
    final phoneController = TextEditingController(text: info.phone);
    final nameControllers = <Language, TextEditingController>{};
    final addressControllers = <Language, TextEditingController>{};
    final sloganControllers = <Language, TextEditingController>{};
    for (final lang in Language.values) {
      nameControllers[lang] = TextEditingController(
        text: info.names[lang] ?? '',
      );
      addressControllers[lang] = TextEditingController(
        text: info.addresses[lang] ?? '',
      );
      sloganControllers[lang] = TextEditingController(
        text: info.slogans[lang] ?? '',
      );
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return DefaultTabController(
          length: Language.values.length,
          child: AlertDialog(
            title: Text(
              strings['restaurantSettings'] as String? ?? 'Restaurant Settings',
            ),
            content: SizedBox(
              width: Responsive.dialogWidth(context, 520),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TabBar(
                      tabs: Language.values
                          .map((lang) => Tab(text: _langLabel(lang)))
                          .toList(),
                    ),
                    SizedBox(height: context.rSize(12)),
                    SizedBox(
                      height: Responsive.dialogHeight(context, 260),
                      child: TabBarView(
                        children: Language.values.map((lang) {
                          final hints = state.stringsFor(lang);
                          return Column(
                            children: [
                              TextField(
                                controller: nameControllers[lang],
                                decoration: InputDecoration(
                                  labelText: 'Name',
                                  hintText: hints['restaurantName'] as String?,
                                ),
                              ),
                              SizedBox(height: context.rSize(12)),
                              TextField(
                                controller: addressControllers[lang],
                                decoration: InputDecoration(
                                  labelText: 'Address',
                                  hintText: hints['address'] as String?,
                                ),
                              ),
                              SizedBox(height: context.rSize(12)),
                              TextField(
                                controller: sloganControllers[lang],
                                decoration: InputDecoration(
                                  labelText: 'Slogan',
                                  hintText: hints['slogan'] as String?,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: context.rSize(16)),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: strings['phone'] as String? ?? 'Phone',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings['cancel'] as String? ?? 'Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings['save'] as String? ?? 'Save'),
              ),
            ],
          ),
        );
      },
    );

    if (saved == true) {
      final names = <Language, String>{};
      final addresses = <Language, String>{};
      final slogans = <Language, String>{};
      for (final lang in Language.values) {
        final name = nameControllers[lang]!.text.trim();
        final address = addressControllers[lang]!.text.trim();
        final slogan = sloganControllers[lang]!.text.trim();
        if (name.isNotEmpty) names[lang] = name;
        if (address.isNotEmpty) addresses[lang] = address;
        if (slogan.isNotEmpty) slogans[lang] = slogan;
      }
      final updated = RestaurantInfo(
        names: names,
        addresses: addresses,
        slogans: slogans,
        phone: phoneController.text.trim(),
      );
      await state.updateRestaurantInfo(updated);
    }

    phoneController.dispose();
    for (final controller in nameControllers.values) {
      controller.dispose();
    }
    for (final controller in addressControllers.values) {
      controller.dispose();
    }
    for (final controller in sloganControllers.values) {
      controller.dispose();
    }
  }

  String _langLabel(Language lang) {
    switch (lang) {
      case Language.ku:
        return 'KU';
      case Language.ar:
        return 'AR';
      case Language.fa:
        return 'FA';
      case Language.en:
        return 'EN';
    }
  }
}
