import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/admin_sidebar.dart';
import '../theme.dart';
import '../utils/responsive.dart';

class AdminLayout extends StatelessWidget {
  final AdminView currentView;
  final Function(AdminView) onChangeView;
  final VoidCallback onLogout;
  final Map<String, dynamic> strings;
  final Widget child;

  const AdminLayout({
    super.key,
    required this.currentView,
    required this.onChangeView,
    required this.onLogout,
    required this.strings,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1024;

        if (isDesktop) {
          return _DesktopLayout(
            currentView: currentView,
            onChangeView: onChangeView,
            onLogout: onLogout,
            strings: strings,
            child: child,
          );
        } else {
          return _MobileLayout(
            currentView: currentView,
            onChangeView: onChangeView,
            onLogout: onLogout,
            strings: strings,
            child: child,
          );
        }
      },
    );
  }
}

class _DesktopLayout extends StatefulWidget {
  final AdminView currentView;
  final Function(AdminView) onChangeView;
  final VoidCallback onLogout;
  final Map<String, dynamic> strings;
  final Widget child;

  const _DesktopLayout({
    required this.currentView,
    required this.onChangeView,
    required this.onLogout,
    required this.strings,
    required this.child,
  });

  @override
  State<_DesktopLayout> createState() => _DesktopLayoutState();
}

class _DesktopLayoutState extends State<_DesktopLayout> {
  @override
  Widget build(BuildContext context) {
    final padH = context.rSize(32);
    final padV = context.rSize(28);
    final cardPad = context.rSize(24);
    final cardRadius = context.rSize(24);
    final sidebarWidth = Responsive.sidebarWidth(context);
    final maxContentWidth = Responsive.contentMaxWidth(context);
    return Scaffold(
      backgroundColor: KetoTheme.adminShell,
      body: Row(
        children: [
          // Sidebar (always visible on desktop)
          SizedBox(
            width: sidebarWidth,
            child: AdminSidebar(
              currentView: widget.currentView,
              onChangeView: widget.onChangeView,
              onLogout: widget.onLogout,
              strings: widget.strings,
              isMobileOpen: false,
              onCloseMobile: () {},
            ),
          ),
          // Main Content
          Expanded(
            child: Container(
              color: KetoTheme.adminShell,
              padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  child: Container(
                    padding: EdgeInsets.all(cardPad),
                    decoration: BoxDecoration(
                      color: KetoTheme.adminSurface,
                      borderRadius: BorderRadius.circular(cardRadius),
                      border: Border.all(color: KetoTheme.adminBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileLayout extends StatefulWidget {
  final AdminView currentView;
  final Function(AdminView) onChangeView;
  final VoidCallback onLogout;
  final Map<String, dynamic> strings;
  final Widget child;

  const _MobileLayout({
    required this.currentView,
    required this.onChangeView,
    required this.onLogout,
    required this.strings,
    required this.child,
  });

  @override
  State<_MobileLayout> createState() => _MobileLayoutState();
}

class _MobileLayoutState extends State<_MobileLayout> {
  bool _isMenuOpen = false;
  final List<AdminView> _history = [];
  bool _ignoreNextHistory = false;

  bool get _canSystemPop => _history.isEmpty && !_isMenuOpen;

  @override
  void didUpdateWidget(covariant _MobileLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ignoreNextHistory) {
      _ignoreNextHistory = false;
      return;
    }
    if (oldWidget.currentView != widget.currentView) {
      _history.add(oldWidget.currentView);
    }
  }

  Future<void> _handleBack() async {
    if (_isMenuOpen) {
      setState(() => _isMenuOpen = false);
      return;
    }
    if (_history.isNotEmpty) {
      final previous = _history.removeLast();
      _ignoreNextHistory = true;
      widget.onChangeView(previous);
      return;
    }
    if (mounted) {
      await Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNarrow = context.isNarrow;
    final outerPadding = context.rSize(isNarrow ? 12 : 16);
    final innerPadding = context.rSize(isNarrow ? 12 : 16);
    return PopScope(
      canPop: _canSystemPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: KetoTheme.adminShell,
        appBar: AppBar(
          title: const Text(
            'ADMIN PANEL',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: KetoTheme.primary,
            ),
          ),
          backgroundColor: KetoTheme.adminSurface,
          elevation: 1,
          surfaceTintColor: Colors.white,
          shadowColor: Colors.black.withValues(alpha: 0.05),
          leading: IconButton(
            icon: const Icon(Icons.menu, color: KetoTheme.primary),
            onPressed: () => setState(() => _isMenuOpen = true),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              // Main Content
              Container(
                color: KetoTheme.adminShell,
                padding: EdgeInsets.all(outerPadding),
                child: Container(
                  decoration: BoxDecoration(
                    color: KetoTheme.adminSurface,
                    borderRadius: BorderRadius.circular(context.rSize(18)),
                    border: Border.all(color: KetoTheme.adminBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.all(innerPadding),
                  child: widget.child,
                ),
              ),
              // Sidebar (overlay on mobile)
              if (_isMenuOpen)
                AdminSidebar(
                  currentView: widget.currentView,
                  onChangeView: (view) {
                    widget.onChangeView(view);
                    setState(() => _isMenuOpen = false);
                  },
                  onLogout: () {
                    widget.onLogout();
                    setState(() => _isMenuOpen = false);
                  },
                  strings: widget.strings,
                  isMobileOpen: _isMenuOpen,
                  onCloseMobile: () => setState(() => _isMenuOpen = false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
