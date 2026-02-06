import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/admin_add_item_v2.dart'; // V2 Screen
import 'screens/admin_categories.dart';
import 'screens/admin_items_list.dart';
import 'screens/admin_layout.dart';
import 'screens/admin_media.dart';
import 'screens/admin_orders.dart';
import 'screens/admin_profiles.dart';
import 'screens/admin_sections.dart';
import 'screens/admin_settings.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'utils/responsive.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final strings = state.strings;
        // Direct access to Dashboard, no login check
        return _AdminDashboardView(strings: strings);
      },
    );
  }
}

class _AdminDashboardView extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminDashboardView({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AdminLayout(
      currentView: state.adminView,
      onChangeView: state.setAdminView,
      onLogout: () {}, // Logout disabled
      strings: strings,
      child: _buildAdminContent(context, state),
    );
  }

  Widget _buildAdminContent(BuildContext context, AppState state) {
    switch (state.adminView) {
      case AdminView.home:
        return _AdminDashboardContent(strings: strings);
      case AdminView.sections:
        return _AdminSectionsContent(strings: strings);
      case AdminView.categories:
        return _AdminCategoriesContent(strings: strings);
      case AdminView.items:
        return _AdminItemsContent(strings: strings);
      case AdminView.upload:
        // Use the NEW V2 Screen
        return AdminAddItemScreenV2(strings: strings);
      case AdminView.settings:
        return _AdminSettingsContent(strings: strings);
      case AdminView.media:
        return _AdminMediaContent(strings: strings);
      case AdminView.profiles:
        return _AdminProfilesContent(strings: strings);
      case AdminView.orders:
        return _AdminOrdersContent(strings: strings);
    }
  }
}

class _AdminDashboardContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminDashboardContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      children: [
        Text(
          strings['welcomeAdmin'] as String? ?? 'Welcome Admin',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w900,
            color: KetoTheme.primary,
          ),
        ),
        SizedBox(height: context.rSize(16)),
        Text(
          strings['dataSummary'] as String? ?? 'Today\'s data summary',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.grey.shade600),
        ),
        SizedBox(height: context.rSize(32)),
        _buildStatsRow(context, [
          _StatCard(
            icon: Icons.restaurant_menu,
            label: strings['totalItems'] as String? ?? 'Total Items',
            value: state.items.length.toString(),
            color: Colors.blue,
          ),
          _StatCard(
            icon: Icons.category,
            label: strings['totalCategories'] as String? ?? 'Total Categories',
            value: state.categories.length.toString(),
            color: Colors.purple,
          ),
        ]),
        SizedBox(height: context.rSize(16)),
        _buildStatsRow(context, [
          _StatCard(
            icon: Icons.layers,
            label: strings['sectionsNavbar'] as String? ?? 'Sections',
            value: state.sections.length.toString(),
            color: Colors.orange,
          ),
          _StatCard(
            icon: Icons.shopping_bag,
            label: strings['todaysOrders'] as String? ?? 'Today\'s Orders',
            value: state.orders.length.toString(),
            color: Colors.green,
          ),
        ]),
        SizedBox(height: context.rSize(32)),
        Container(
          padding: EdgeInsets.all(context.rSize(24)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings['quickTips'] as String? ?? 'Quick Tips',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              SizedBox(height: context.rSize(16)),
              _TipItem(
                icon: Icons.add_circle,
                text:
                    strings['tipAdd'] as String? ??
                    'Go to "Add" section to add food items',
              ),
              _TipItem(
                icon: Icons.edit,
                text:
                    strings['tipEdit'] as String? ??
                    'You can edit prices and images in "Items List"',
              ),
              _TipItem(
                icon: Icons.save,
                text:
                    strings['tipSave'] as String? ??
                    'Always click "Save" button after making changes',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(BuildContext context, List<Widget> cards) {
    final gap = context.rSize(16);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < context.rSize(520);
        if (isNarrow) {
          return Column(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) SizedBox(height: gap),
              ],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: cards[0]),
            SizedBox(width: gap),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.rSize(24)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(context.rSize(12)),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: context.rSize(24)),
          ),
          SizedBox(height: context.rSize(16)),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: KetoTheme.primary,
            ),
          ),
          SizedBox(height: context.rSize(4)),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _TipItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.rSize(12)),
      child: Row(
        children: [
          Icon(icon, color: KetoTheme.accent, size: context.rSize(20)),
          SizedBox(width: context.rSize(12)),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _AdminSectionsContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminSectionsContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminSectionsScreen(strings: strings);
  }
}

class _AdminCategoriesContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminCategoriesContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminCategoriesScreen(strings: strings);
  }
}

class _AdminItemsContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminItemsContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AdminItemsListScreen(
      strings: strings,
      initialCategoryId: state.adminItemsCategoryId,
    );
  }
}

class _AdminSettingsContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminSettingsContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminSettingsScreen(strings: strings);
  }
}

class _AdminMediaContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminMediaContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminMediaScreen(strings: strings);
  }
}

class _AdminProfilesContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminProfilesContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminProfilesScreen(strings: strings);
  }
}

class _AdminOrdersContent extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _AdminOrdersContent({required this.strings});

  @override
  Widget build(BuildContext context) {
    return AdminOrdersScreen(strings: strings);
  }
}
