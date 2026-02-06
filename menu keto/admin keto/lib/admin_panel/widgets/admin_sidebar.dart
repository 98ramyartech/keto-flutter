import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';

class AdminSidebar extends StatelessWidget {
  final AdminView currentView;
  final Function(AdminView) onChangeView;
  final VoidCallback onLogout;
  final Map<String, dynamic> strings;
  final bool isMobileOpen;
  final VoidCallback onCloseMobile;

  const AdminSidebar({
    super.key,
    required this.currentView,
    required this.onChangeView,
    required this.onLogout,
    required this.strings,
    required this.isMobileOpen,
    required this.onCloseMobile,
  });

  @override
  Widget build(BuildContext context) {
    final sidebarWidth = Responsive.sidebarWidth(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final shadowOffset = Offset(isRtl ? -4 : 4, 0);
    return Stack(
      children: [
        // Mobile Overlay
        if (isMobileOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: onCloseMobile,
              child: Container(color: Colors.black.withValues(alpha: 0.6)),
            ),
          ),

        // Sidebar
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: sidebarWidth,
            decoration: BoxDecoration(
              color: KetoTheme.adminSurface,
              border: Border.all(color: KetoTheme.adminBorder),
              boxShadow: isMobileOpen
                  ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: shadowOffset,
                    ),
                  ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 14,
                        offset: shadowOffset,
                      ),
                    ],
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: EdgeInsets.all(context.rSize(24)),
                  decoration: BoxDecoration(
                    color: KetoTheme.adminSurface,
                    border: Border(
                      bottom: BorderSide(color: KetoTheme.adminBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: context.rSize(32),
                        height: context.rSize(32),
                        decoration: BoxDecoration(
                          color: KetoTheme.primary,
                          borderRadius: BorderRadius.circular(
                            context.rSize(8),
                          ),
                        ),
                        child: const Icon(
                          Icons.store,
                          color: KetoTheme.accent,
                          size: 18,
                        ),
                      ),
                      SizedBox(width: context.rSize(8)),
                      Text(
                        'ADMIN',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: KetoTheme.primary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),

                // Navigation Items
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(context.rSize(16)),
                    children: [
                      // Main Section
                      _SectionHeader(label: 'Main'),
                      _NavItem(
                        icon: Icons.dashboard,
                        label: strings['dashboard'] as String? ?? 'Dashboard',
                        isActive: currentView == AdminView.home,
                        onTap: () => onChangeView(AdminView.home),
                      ),
                      _NavItem(
                        icon: Icons.shopping_bag,
                        label: strings['orders'] as String? ?? 'Orders',
                        isActive: currentView == AdminView.orders,
                        onTap: () => onChangeView(AdminView.orders),
                      ),

                      SizedBox(height: context.rSize(24)),
                      _SectionHeader(label: 'Menu'),
                      _NavItem(
                        icon: Icons.layers,
                        label:
                            strings['sectionsNavbar'] as String? ?? 'Sections',
                        isActive: currentView == AdminView.sections,
                        onTap: () => onChangeView(AdminView.sections),
                      ),
                      _NavItem(
                        icon: Icons.list,
                        label: strings['categories'] as String? ?? 'Categories',
                        isActive: currentView == AdminView.categories,
                        onTap: () => onChangeView(AdminView.categories),
                      ),
                      _NavItem(
                        icon: Icons.restaurant_menu,
                        label: strings['allItems'] as String? ?? 'All Items',
                        isActive: currentView == AdminView.items,
                        onTap: () => onChangeView(AdminView.items),
                      ),
                      SizedBox(height: context.rSize(8)),
                      _NavItem(
                        icon: Icons.add_circle,
                        label:
                            strings['addProduct'] as String? ?? 'Add Product',
                        isActive: currentView == AdminView.upload,
                        onTap: () => onChangeView(AdminView.upload),
                        isAction: true,
                      ),

                      SizedBox(height: context.rSize(24)),
                      _SectionHeader(label: 'Management'),
                      _NavItem(
                        icon: Icons.person,
                        label: 'Profiles',
                        isActive: currentView == AdminView.profiles,
                        onTap: () => onChangeView(AdminView.profiles),
                      ),
                      _NavItem(
                        icon: Icons.image,
                        label:
                            strings['mediaLibrary'] as String? ??
                            'Media Library',
                        isActive: currentView == AdminView.media,
                        onTap: () => onChangeView(AdminView.media),
                      ),
                      _NavItem(
                        icon: Icons.settings,
                        label:
                            strings['settingsNavbar'] as String? ?? 'Settings',
                        isActive: currentView == AdminView.settings,
                        onTap: () => onChangeView(AdminView.settings),
                      ),
                    ],
                  ),
                ),

                // Logout Button
                Container(
                  padding: EdgeInsets.all(context.rSize(16)),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: KetoTheme.adminBorder),
                    ),
                    color: KetoTheme.adminShell,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout, size: 20),
                      label: Text(
                        strings['logoutButton'] as String? ?? 'Logout',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: BorderSide(
                          color: Colors.red.withValues(alpha: 0.3),
                        ),
                        padding: EdgeInsets.symmetric(
                          vertical: context.rSize(12),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(16),
        vertical: context.rSize(8),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: Colors.grey.shade600,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final bool isAction;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.isAction = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor = isActive
        ? KetoTheme.primary.withValues(alpha: 0.08)
        : KetoTheme.adminSurface;
    final Color borderColor = isActive
        ? KetoTheme.primary.withValues(alpha: 0.18)
        : KetoTheme.adminBorder;
    final Color iconColor = isActive ? KetoTheme.primary : Colors.grey.shade700;
    final Color textColor = isActive ? KetoTheme.primary : Colors.grey.shade800;

      return Padding(
        padding: EdgeInsets.only(
          bottom: isAction ? context.rSize(16) : context.rSize(6),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.rSize(12),
                vertical: context.rSize(12),
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isAction
                    ? (isActive ? KetoTheme.accent : KetoTheme.adminBorder)
                    : borderColor,
                width: isAction ? 1.4 : 1,
              ),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: isAction && isActive ? KetoTheme.primary : iconColor,
                  ),
                  SizedBox(width: context.rSize(12)),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                        fontSize: 14,
                        color: isAction && isActive
                          ? KetoTheme.primary
                          : textColor,
                    ),
                  ),
                ),
                if (isActive)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: KetoTheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
