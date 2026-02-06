import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/pos_printer_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_card.dart';
import '../widgets/menu_item_card.dart';
import '../widgets/printer_settings_dialog.dart';
import '../widgets/top_header.dart';
import '../utils/responsive.dart';
import '../widgets/app_image.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  DateTime? _lastBackPress;
  final GlobalKey _footerLogoKey = GlobalKey();
  final GlobalKey _phoneChipKey = GlobalKey();
  final GlobalKey _searchBarKey = GlobalKey();
  final GlobalKey _teamButtonKey = GlobalKey();
  final GlobalKey _mainSectionKey = GlobalKey();
  final ScrollController _itemsScrollController = ScrollController();
  Timer? _idleTimer;
  bool _demoActive = false;
  int _demoToken = 0;
  OverlayEntry? _logoFlightEntry;
  AnimationController? _logoFlightCtrl;
  bool _isLogoFlying = false;
  bool _logoFlightListenerAdded = false;

  @override
  void initState() {
    super.initState();
    _scheduleIdleTimer();
  }

  Future<bool> _onWillPop() async {
    final state = context.read<AppState>();
    // If not on home, navigate back (to start) and prevent app exit
    if (state.view != AppView.home) {
      state.back();
      return false;
    }

    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      final message = state.strings['pressBackAgain'] as String;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
      return false;
    }
    // Second quick press: allow exit
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final t = state.strings;
        final headerBarHeight = context.rSize(64);
        final headerBar = TopHeaderBar(
          height: headerBarHeight,
          isHome: state.view == AppView.home,
          cartCount: state.cartCount,
          lang: state.language,
          onLanguageChanged: state.setLanguage,
          onBack: state.back,
          onOpenCart: state.goCart,
        );
        final header = TopHeader(
          isHome: state.view == AppView.home,
          restaurantName: state.restaurantName,
          address: state.restaurantAddress,
          phone: state.restaurantPhone,
          sections: state.sections,
          activeSectionId: state.activeSectionId ?? '',
          cartCount: state.cartCount,
          lang: state.language,
          onLanguageChanged: state.setLanguage,
          onBack: state.back,
          onSectionSelected: state.selectSection,
          onOpenCart: state.goCart,
          onSync: state.refreshRemote,
          showNavBar: false,
          phoneChipKey: _phoneChipKey,
          sectionKeys: {'main': _mainSectionKey},
        );
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _handleUserInteraction(),
          onPointerSignal: (_) => _handleUserInteraction(),
          child: Directionality(
            textDirection: state.language.direction,
            child: PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) async {
                if (didPop) return;
                final allow = await _onWillPop();
                if (allow && context.mounted) {
                  Navigator.of(context).maybePop();
                }
              },
              child: Scaffold(
                backgroundColor: KetoTheme.bgMain,
                body: SafeArea(
                  child: NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) {
                      return [
                        if (state.loading)
                          const SliverToBoxAdapter(
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              backgroundColor: Colors.transparent,
                              color: KetoTheme.accent,
                            ),
                          ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _PinnedHeaderDelegate(
                            height: headerBarHeight,
                            child: headerBar,
                          ),
                        ),
                        SliverToBoxAdapter(child: header),
                      ];
                    },
                    body: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: _buildView(context, state, t),
                    ),
                  ),
                ),
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.centerFloat,
                floatingActionButton:
                    state.view != AppView.cart && state.cart.isNotEmpty
                    ? _CartDock(
                        totalLabel: t['showOrder'] as String,
                        total: state.formatCurrency(state.cartTotal),
                        currency: t['currency'] as String,
                        count: state.cartCount,
                        onTap: state.goCart,
                      )
                    : null,
              bottomNavigationBar: _FooterBanner(
                slogan: state.restaurantSlogan,
                logoPath: 'assets/mazinlogo.jpeg',
                logoKey: _footerLogoKey,
                onLogoTap: _handleFooterLogoTap,
                isLogoFlying: _isLogoFlying,
              ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _itemsScrollController.dispose();
    _logoFlightCtrl?.dispose();
    _logoFlightEntry?.remove();
    super.dispose();
  }

  void _startLogoFlight() {
    if (!mounted) return;
    _logoFlightEntry?.remove();
    _logoFlightEntry = null;

    if (_logoFlightCtrl == null) {
      _logoFlightCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 7600),
      );
    } else {
      _logoFlightCtrl!.stop();
      _logoFlightCtrl!.reset();
      _logoFlightCtrl!.duration = const Duration(milliseconds: 7600);
    }
    final overlay = Overlay.of(context);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (overlayBox == null) return;

    final startRect = _rectForKey(_footerLogoKey, overlayBox);
    if (startRect == null) return;
    final start = startRect.center;

    final paddingTop = MediaQuery.of(context).padding.top;
    final maxLift = math.max(0.0, start.dy - (paddingTop + context.rSize(64)));
    if (maxLift <= 0) return;
    final logoSize = context.rSize(52);
    final teamRect = _rectForKey(_teamButtonKey, overlayBox);
    final landingCenterY = teamRect != null
        ? (teamRect.top - (logoSize / 2))
        : start.dy;
    final landingLift = ((start.dy - landingCenterY) / maxLift).clamp(0.0, 1.0);
    final peakLift = math.max(0.7, landingLift + 0.06).clamp(0.0, 1.0);
    var bounceLift = (landingLift + 0.3).clamp(0.0, 1.0);
    if (bounceLift >= peakLift) {
      bounceLift = (peakLift - 0.04).clamp(0.0, peakLift);
    }

    final controller = _logoFlightCtrl!;
    if (!_logoFlightListenerAdded) {
      controller.addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _logoFlightEntry?.remove();
          _logoFlightEntry = null;
          if (mounted && _isLogoFlying) {
            setState(() {
              _isLogoFlying = false;
            });
          }
        }
      });
      _logoFlightListenerAdded = true;
    }
    if (mounted) {
      setState(() {
        _isLogoFlying = true;
      });
    }
    final liftAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: peakLift,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 22,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: peakLift,
          end: landingLift,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 24,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: landingLift,
          end: bounceLift,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: bounceLift,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 44,
      ),
    ]).animate(controller);

    _logoFlightEntry = OverlayEntry(
      builder: (context) {
        return Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final lift = liftAnimation.value;
                final offset = Offset(start.dx, start.dy - maxLift * lift);
                final float = math.sin(controller.value * math.pi);
                final scale = 1.0 + (0.22 * lift) + (0.03 * float);
                final rotX = (0.18 - 0.34 * lift) + (0.01 * float);
                final rotZ = 0.02 * math.sin(controller.value * math.pi * 2);
                final size = context.rSize(52);
                final nearGround = (1.0 - lift).clamp(0.0, 1.0);
                final landingPhase = ((controller.value - 0.6) / 0.4).clamp(
                  0.0,
                  1.0,
                );
                final squash = nearGround * nearGround * 0.14 * landingPhase;
                final shadowScale = 0.55 + (0.6 * nearGround);
                final shadowOpacity = 0.06 + (0.24 * nearGround);
                final shadowWidth = size * 0.9;
                final shadowHeight = size * 0.22;
                final shadowY = start.dy + (size * 0.28);
                return Stack(
                  children: [
                    Positioned(
                      left: start.dx - (shadowWidth / 2),
                      top: shadowY - (shadowHeight / 2),
                      child: Transform.scale(
                        scaleX: shadowScale,
                        scaleY: 1.0,
                        alignment: Alignment.center,
                        child: Opacity(
                          opacity: shadowOpacity,
                          child: Container(
                            width: shadowWidth,
                            height: shadowHeight,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(shadowHeight),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: shadowOpacity * 0.6,
                                  ),
                                  blurRadius: 10,
                                  spreadRadius: 0,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: offset.dx - (size / 2),
                      top: offset.dy - (size / 2),
                      child: Transform.scale(
                        scale: scale,
                        alignment: Alignment.center,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0014)
                            ..rotateX(rotX)
                            ..rotateZ(rotZ),
                          child: Transform.scale(
                            scaleX: 1.0 + squash,
                            scaleY: 1.0 - (squash * 0.7),
                            alignment: Alignment.center,
                            child: _buildFlyingLogo(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    overlay.insert(_logoFlightEntry!);
    controller.forward(from: 0);
  }

  void _handleFooterLogoTap() {
    _startLogoFlight();
    if (!mounted) return;
    final state = context.read<AppState>();
    unawaited(state.refreshRemoteSilent());
  }

  Rect? _rectForKey(GlobalKey key, RenderBox overlayBox) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final render = ctx.findRenderObject();
    if (render is! RenderBox || !render.hasSize) return null;
    final topLeft = render.localToGlobal(Offset.zero, ancestor: overlayBox);
    return topLeft & render.size;
  }

  Widget _buildFlyingLogo(BuildContext context) {
    final size = context.rSize(52);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: KetoTheme.accent, width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD166).withValues(alpha: 0.12),
            blurRadius: 12,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/mazinlogo.jpeg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: KetoTheme.primary,
                  child: Icon(
                    Icons.restaurant,
                    size: 20,
                    color: KetoTheme.accent,
                  ),
                );
              },
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.35, -0.55),
                  radius: 0.8,
                  colors: [
                    Colors.white.withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildView(
    BuildContext context,
    AppState state,
    Map<String, dynamic> t,
  ) {
    switch (state.view) {
      case AppView.home:
        return _HomeView(
          strings: t,
          searchBarKey: _searchBarKey,
          teamButtonKey: _teamButtonKey,
        );
      case AppView.items:
        return _ItemsView(strings: t, controller: _itemsScrollController);
      case AppView.profiles:
        return _ProfilesView(strings: t);
      case AppView.profileDetails:
        return _ProfileDetailsView(strings: t);
      case AppView.cart:
        return _CartView(strings: t);
    }
  }
}

extension _IdleDemoHelpers on _HomeShellState {
  void _handleUserInteraction() {
    if (_demoActive) {
      _stopDemo(resetToMain: true);
    }
    _scheduleIdleTimer();
  }

  void _scheduleIdleTimer() {
    if (!mounted || _demoActive) return;
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 60), _startDemo);
  }

  void _startDemo() {
    if (!mounted || _demoActive) return;
    _demoActive = true;
    _demoToken++;
    context.read<AppState>().setSearch('');
    final token = _demoToken;
    _runDemoLoop(token);
  }

  void _stopDemo({bool resetToMain = false}) {
    if (!_demoActive) return;
    _demoActive = false;
    _demoToken++;
    if (resetToMain && mounted) {
      final state = context.read<AppState>();
      if (state.sections.isNotEmpty) {
        final mainSection = state.sections.firstWhere(
          (s) => s.id == 'main',
          orElse: () => state.sections.first,
        );
        state.selectSection(mainSection.id);
      }
    }
  }

  bool _demoStillActive(int token) {
    return mounted && _demoActive && token == _demoToken;
  }

  Future<void> _runDemoLoop(int token) async {
    await Future.delayed(const Duration(milliseconds: 400));
    while (_demoStillActive(token)) {
      await _demoShowCategory(token, sectionId: 'sweets', categoryId: 'sweets');
      if (!_demoStillActive(token)) break;
      await _demoShowCategory(token, sectionId: 'main', categoryId: 'grilled');
      if (!_demoStillActive(token)) break;
      await _demoShowCategory(
        token,
        sectionId: 'main',
        categoryId: 'main_dishes',
      );
    }
  }

  Future<void> _demoShowCategory(
    int token, {
    required String sectionId,
    required String categoryId,
  }) async {
    if (!_demoStillActive(token)) return;
    final state = context.read<AppState>();
    if (state.sections.isEmpty) {
      await Future.delayed(const Duration(seconds: 2));
      return;
    }
    final targetSection = state.sections.firstWhere(
      (s) => s.id == sectionId,
      orElse: () => state.sections.first,
    );
    state.selectSection(targetSection.id);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!_demoStillActive(token)) return;

    final categories =
        state.categories
            .where((c) => c.sectionId == targetSection.id && c.isActive)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    if (categories.isEmpty) {
      await Future.delayed(const Duration(seconds: 2));
      return;
    }
    final targetCategory = categories.firstWhere(
      (c) => c.id == categoryId,
      orElse: () => categories.first,
    );
    state.selectCategory(targetCategory.id);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!_demoStillActive(token)) return;

    await _resetItemsScroll(token);
    await _autoScrollItems(token);
    await Future.delayed(const Duration(milliseconds: 800));
  }

  Future<void> _resetItemsScroll(int token) async {
    for (var i = 0; i < 20; i++) {
      if (!_demoStillActive(token)) return;
      if (_itemsScrollController.hasClients) {
        _itemsScrollController.jumpTo(0);
        return;
      }
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> _autoScrollItems(int token) async {
    for (var i = 0; i < 20; i++) {
      if (!_demoStillActive(token)) return;
      if (_itemsScrollController.hasClients) break;
      await Future.delayed(const Duration(milliseconds: 120));
    }
    if (!_demoStillActive(token)) return;
    if (!_itemsScrollController.hasClients) {
      await Future.delayed(const Duration(seconds: 2));
      return;
    }
    final maxExtent = _itemsScrollController.position.maxScrollExtent;
    if (maxExtent <= 0) {
      await Future.delayed(const Duration(seconds: 2));
      return;
    }
    final pixelsPerSecond = 40.0;
    final durationMs = (maxExtent / pixelsPerSecond * 1000).round().clamp(
      4000,
      300000,
    );
    try {
      await _itemsScrollController.animateTo(
        maxExtent,
        duration: Duration(milliseconds: durationMs),
        curve: Curves.linear,
      );
    } catch (_) {
      // Ignore interruption when user interacts.
    }
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  const _PinnedHeaderDelegate({required this.height, required this.child});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _PinnedHeaderDelegate oldDelegate) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}

class _ConstrainedBody extends StatelessWidget {
  final Widget child;

  const _ConstrainedBody({required this.child});

  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.contentMaxWidth(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  final Map<String, dynamic> strings;
  final GlobalKey searchBarKey;
  final GlobalKey teamButtonKey;

  const _HomeView({
    required this.strings,
    required this.searchBarKey,
    required this.teamButtonKey,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isCompact = context.isNarrow;
    final gridCount = 1;
    final gridSpacing = context.rSize(12);
    final gridAspect = 1.15;
    final teamLabel = '${state.restaurantName} ${strings['team']}';
    final teamFontSize = context.rSize(isCompact ? 16 : 18);
    final teamTextStyle =
        Theme.of(context).textTheme.titleLarge?.copyWith(
          color: KetoTheme.accent,
          fontWeight: FontWeight.w900,
          fontSize: teamFontSize,
        ) ??
        TextStyle(
          color: KetoTheme.accent,
          fontWeight: FontWeight.w900,
          fontSize: teamFontSize,
        );
    final itemCountByCategory = <String, int>{};
    for (final item in state.items) {
      itemCountByCategory[item.categoryId] =
          (itemCountByCategory[item.categoryId] ?? 0) + 1;
    }

    return _ConstrainedBody(
      child: ListView(
        key: const ValueKey('home'),
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(10),
          context.rSize(16),
          context.rSize(120),
        ),
        children: [
          // Search Bar
          Container(
            key: searchBarKey,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(context.rSize(22)),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: strings['search'] as String,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: KetoTheme.accent,
                  size: context.rSize(20),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: context.rSize(28),
                  vertical: context.rSize(20),
                ),
                filled: false,
              ),
              onChanged: state.setSearch,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          SizedBox(height: context.rSize(24)),

          // Team Button
          Container(
            key: teamButtonKey,
            width: double.infinity,
            decoration: BoxDecoration(
              color: KetoTheme.primary,
              borderRadius: BorderRadius.circular(context.rSize(22)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: state.goProfiles,
                borderRadius: BorderRadius.circular(context.rSize(22)),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.rSize(20),
                    vertical: context.rSize(16),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxTextWidth =
                          constraints.maxWidth - context.rSize(72);
                      final safeMaxWidth = maxTextWidth > 0
                          ? maxTextWidth
                          : constraints.maxWidth;
                      return Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: context.rSize(12),
                        runSpacing: context.rSize(6),
                        children: [
                          Icon(
                            Icons.people_alt_outlined,
                            color: KetoTheme.accent,
                            size: context.rSize(24),
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: safeMaxWidth),
                            child: Text(
                              teamLabel,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: teamTextStyle,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: context.rSize(24)),

          // Category Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.visibleCategories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridCount,
              crossAxisSpacing: gridSpacing,
              mainAxisSpacing: gridSpacing,
              childAspectRatio: gridAspect,
            ),
            itemBuilder: (context, index) {
              final cat = state.visibleCategories[index];
              final itemCount = itemCountByCategory[cat.id] ?? 0;
              return CategoryCard(
                category: cat,
                itemCount: itemCount,
                lang: state.language,
                strings: strings,
                onTap: () => state.selectCategory(cat.id),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ItemsView extends StatelessWidget {
  final Map<String, dynamic> strings;
  final ScrollController? controller;
  const _ItemsView({required this.strings, this.controller});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final category = state.currentCategory;
    final items = state.visibleItems;
    final qtyByItemId = <int, int>{
      for (final line in state.cart) line.item.id: line.quantity,
    };
    return _ConstrainedBody(
      child: ListView.builder(
        key: const ValueKey('items'),
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(8),
          context.rSize(16),
          context.rSize(120),
        ),
        itemCount: 1 + (items.isEmpty ? 1 : items.length),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Builder(
                  builder: (context) {
                    final isCompact = context.isNarrow;
                    final titleGroup = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            category?.label(state.language) ?? '',
                            style:
                                Theme.of(
                                  context,
                                ).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: KetoTheme.primary,
                                  height: 1.1,
                                ) ??
                                const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  color: KetoTheme.primary,
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: context.rSize(10)),
                        Container(
                          width: context.rSize(6),
                          height: context.rSize(30),
                          decoration: BoxDecoration(
                            color: KetoTheme.accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ],
                    );

                    final badge = Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rSize(12),
                        vertical: context.rSize(8),
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F4E5),
                        borderRadius: BorderRadius.circular(context.rSize(14)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.eco,
                            size: 16,
                            color: Color(0xFF76A35A),
                          ),
                          SizedBox(width: context.rSize(6)),
                          Text(
                            strings['premiumKeto'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF76A35A),
                            ),
                          ),
                        ],
                      ),
                    );

                    final rtl = state.language.isRtl;
                    final children = rtl
                        ? <Widget>[
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: titleGroup,
                              ),
                            ),
                            SizedBox(width: context.rSize(12)),
                            badge,
                          ]
                        : <Widget>[
                            badge,
                            SizedBox(width: context.rSize(12)),
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: titleGroup,
                              ),
                            ),
                          ];

                    if (isCompact) {
                      return Column(
                        crossAxisAlignment: rtl
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          titleGroup,
                          SizedBox(height: context.rSize(8)),
                          badge,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: children,
                    );
                  },
                ),
                SizedBox(height: context.rSize(16)),
              ],
            );
          }

          if (items.isEmpty) {
            return Padding(
              padding: EdgeInsets.only(top: context.rSize(32)),
              child: Center(
                child: Text(
                  strings['noItems'] as String,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            );
          }

          final item = items[index - 1];
          return Padding(
            padding: EdgeInsets.only(bottom: context.rSize(18)),
            child: MenuItemCard(
              item: item,
              lang: state.language,
              strings: strings,
              quantity: qtyByItemId[item.id] ?? 0,
              onAdd: () => state.addToCart(item),
              onRemove: () => state.removeFromCart(item),
            ),
          );
        },
      ),
    );
  }
}

class _ProfilesView extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _ProfilesView({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return _ConstrainedBody(
      child: ListView(
        key: const ValueKey('profiles'),
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(10),
          context.rSize(16),
          context.rSize(120),
        ),
        children: [
          Text(
            '${state.restaurantName} ${strings['team']}',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: context.rSize(8)),
          Text(
            strings['teamIntro'] as String? ?? '',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          SizedBox(height: context.rSize(12)),
          ...state.roles.map((role) {
            final roleProfiles = state.profiles
                .where((p) => p.role == role.id && p.isActive)
                .toList();
            if (roleProfiles.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: EdgeInsets.only(bottom: context.rSize(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.label(state.language).toUpperCase(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: KetoTheme.accent,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: context.rSize(10)),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final spacing = context.rSize(12);
                      final maxWidth = constraints.maxWidth;
                      final minCardWidth = context.rSize(140);
                      final count = (maxWidth / (minCardWidth + spacing))
                          .floor()
                          .clamp(1, 4);
                      final cardWidth =
                          (maxWidth - (spacing * (count - 1))) / count;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: roleProfiles
                            .map(
                              (p) => GestureDetector(
                                onTap: () => state.openProfile(p),
                                child: SizedBox(
                                  width: cardWidth,
                                  child: Container(
                                    padding: EdgeInsets.all(context.rSize(12)),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        context.rSize(18),
                                      ),
                                      border: Border.all(
                                        color: Colors.grey.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.04,
                                          ),
                                          blurRadius: 14,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        CircleAvatar(
                                          radius: context.rSize(34),
                                          backgroundColor: KetoTheme.accent
                                              .withValues(alpha: 0.1),
                                          backgroundImage: p.image.isNotEmpty
                                              ? appImageProvider(p.image)
                                              : null,
                                          child: p.image.isEmpty
                                              ? Text(
                                                  p
                                                      .displayName(
                                                        state.language,
                                                      )
                                                      .characters
                                                      .first,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: KetoTheme.primary,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        SizedBox(height: context.rSize(10)),
                                        Text(
                                          p.displayName(state.language),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ProfileDetailsView extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _ProfileDetailsView({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.selectedProfile;
    if (profile == null) {
      return const SizedBox.shrink();
    }
    final role = state.roles.firstWhere(
      (r) => r.id == profile.role,
      orElse: () => state.roles.first,
    );
    return _ConstrainedBody(
      child: ListView(
        key: const ValueKey('profile-details'),
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(10),
          context.rSize(16),
          context.rSize(120),
        ),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(context.rSize(28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                SizedBox(height: context.rSize(16)),
                CircleAvatar(
                  radius: context.rSize(48),
                  backgroundColor: KetoTheme.accent.withValues(alpha: 0.12),
                  backgroundImage: profile.image.isNotEmpty
                      ? appImageProvider(profile.image)
                      : null,
                  child: profile.image.isEmpty
                      ? Text(
                          profile.displayName(state.language).characters.first,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: KetoTheme.primary,
                          ),
                        )
                      : null,
                ),
                SizedBox(height: context.rSize(12)),
                Text(
                  profile.displayName(state.language),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                SizedBox(height: context.rSize(6)),
                Text(
                  role.label(state.language),
                  style: const TextStyle(
                    color: KetoTheme.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: context.rSize(14)),
                if (profile.bio(state.language)?.isNotEmpty ?? false)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.rSize(18),
                      vertical: context.rSize(6),
                    ),
                    child: Text(
                      profile.bio(state.language)!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                SizedBox(height: context.rSize(16)),
                _ContactTile(icon: Icons.phone, label: profile.phone),
                _ContactTile(icon: Icons.mail_outline, label: profile.email),
                SizedBox(height: context.rSize(18)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String? label;
  const _ContactTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    if (label == null || label!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(16),
        vertical: context.rSize(6),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.rSize(12),
          vertical: context.rSize(12),
        ),
        decoration: BoxDecoration(
          color: KetoTheme.bgMain,
          borderRadius: BorderRadius.circular(context.rSize(14)),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, color: KetoTheme.primary),
            SizedBox(width: context.rSize(10)),
            Expanded(
              child: Text(
                label!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartView extends StatelessWidget {
  final Map<String, dynamic> strings;
  const _CartView({required this.strings});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orderLabel = strings['myOrder'] as String? ?? 'My Order';
    final clearLabel = strings['clearAll'] as String? ?? 'Clear all';
    final printLabel = strings['printReceipt'] as String? ?? 'Print';
    if (state.cart.isEmpty) {
      return _ConstrainedBody(
        child: Center(
          key: const ValueKey('cart-empty'),
          child: Padding(
            padding: EdgeInsets.all(context.rSize(32)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: context.rSize(56),
                  color: Colors.grey,
                ),
                SizedBox(height: context.rSize(16)),
                Text(
                  strings['emptyBasket'] as String,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                SizedBox(height: context.rSize(16)),
                FilledButton(
                  onPressed: state.goHome,
                  child: Text(strings['backToHome'] as String),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _ConstrainedBody(
      child: ListView(
        key: const ValueKey('cart-full'),
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(10),
          context.rSize(16),
          context.rSize(140),
        ),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final useWrap = constraints.maxWidth < context.rSize(360);
              final title = Text(
                orderLabel,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              );
              final printButton = FilledButton.icon(
                onPressed: () => _handlePrint(context, state, strings),
                icon: const Icon(Icons.print),
                label: Text(printLabel),
              );
              final clearButton = TextButton.icon(
                onPressed: state.clearCart,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(clearLabel),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
              );

              if (useWrap) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    SizedBox(height: context.rSize(10)),
                    Wrap(
                      spacing: context.rSize(10),
                      runSpacing: context.rSize(8),
                      children: [printButton, clearButton],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: title),
                  printButton,
                  SizedBox(width: context.rSize(10)),
                  clearButton,
                ],
              );
            },
          ),
          SizedBox(height: context.rSize(14)),
          ...state.cart.map((line) {
            return Container(
              margin: EdgeInsets.only(bottom: context.rSize(12)),
              padding: EdgeInsets.all(context.rSize(12)),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(context.rSize(18)),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < context.rSize(320);
                  final thumbSize = context.rSize(56);
                  final thumbLabel =
                      line.item.emoji ??
                      line.item.name(state.language).characters.first;
                  final thumbFallback = Center(
                    child: Text(
                      thumbLabel,
                      style: const TextStyle(fontSize: 20),
                    ),
                  );
                  final thumb = Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: KetoTheme.bgMain,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.12),
                      ),
                    ),
                    child: ClipOval(
                      child: line.item.image.trim().isNotEmpty
                          ? AppImage(
                              source: line.item.image,
                              fit: BoxFit.cover,
                              width: thumbSize,
                              height: thumbSize,
                              placeholder: thumbFallback,
                              errorWidget: thumbFallback,
                            )
                          : thumbFallback,
                    ),
                  );
                  final info = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        line.item.name(state.language),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: context.rSize(4)),
                      Text(
                        '${state.formatCurrency(line.item.price)} ${strings['currency']}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  );
                  final qty = _QtyChip(
                    quantity: line.quantity,
                    onAdd: () => state.addToCart(line.item),
                    onRemove: () => state.removeFromCart(line.item),
                  );

                  if (isNarrow) {
                    final align = state.language.isRtl
                        ? Alignment.centerLeft
                        : Alignment.centerRight;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            thumb,
                            SizedBox(width: context.rSize(12)),
                            Expanded(child: info),
                          ],
                        ),
                        SizedBox(height: context.rSize(10)),
                        Align(alignment: align, child: qty),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      thumb,
                      SizedBox(width: context.rSize(12)),
                      Expanded(child: info),
                      qty,
                    ],
                  );
                },
              ),
            );
          }),
          Container(
            padding: EdgeInsets.all(context.rSize(16)),
            decoration: BoxDecoration(
              color: KetoTheme.primary,
              borderRadius: BorderRadius.circular(context.rSize(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings['totalPriceLabel'] as String,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: context.rSize(6)),
                Text(
                  '${state.formatCurrency(state.cartTotal)} ${strings['currency']}',
                  style: const TextStyle(
                    color: KetoTheme.accent,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _handlePrint(
  BuildContext context,
  AppState state,
  Map<String, dynamic> strings,
) async {
  final options = await _promptPrintOptions(context, strings);
  if (!context.mounted) return;
  if (options == null) return;

  var settings = PosPrinterService.instance.loadSettings();
  if (settings == null || !settings.isValid) {
    settings = await PosPrinterService.instance.autoDetectSettings(
      includeBluetooth: true,
    );
    if (!context.mounted) return;
    if (settings != null) {
      await PosPrinterService.instance.saveSettings(settings);
      if (!context.mounted) return;
    } else {
      settings = await _promptPrinterSettings(context, strings);
      if (!context.mounted) return;
      if (settings == null) return;
      await PosPrinterService.instance.saveSettings(settings);
      if (!context.mounted) return;
    }
  }

  final lines = state.cart
      .map(
        (line) => ReceiptLine(
          name: line.item.name(state.language),
          quantity: line.quantity,
          price: state.formatCurrency(line.total),
        ),
      )
      .toList();

  final totalLabel = strings['totalPriceLabel'] as String? ?? 'Total';
  final totalValue = state.formatCurrency(state.cartTotal);
  final customerLabel = strings['receiptFor'] as String? ?? 'Receipt for';
  final orderTypeLabel = strings['orderType'] as String? ?? 'Order type';
  final orderTypeValue = options.orderType == _OrderType.hall
      ? (strings['dineIn'] as String? ?? 'Hall')
      : (strings['takeaway'] as String? ?? 'Takeaway');
  final restaurantName =
      state.stringsFor(Language.en)['restaurantName'] as String? ??
      'Mazin For Keto';
  final printingLabel = strings['printing'] as String? ?? 'Printing...';
  final currency = strings['currency'] as String? ?? '';

  try {
    await _runWithProgress(context, printingLabel, () async {
      await PosPrinterService.instance.printReceipt(
        settings: settings!,
        restaurantName: restaurantName,
        logoAssetPath: 'assets/mazinlogo.jpeg',
        customerLabel: customerLabel,
        customerName: options.name,
        orderTypeLabel: orderTypeLabel,
        orderType: orderTypeValue,
        lines: lines,
        totalLabel: totalLabel,
        totalValue: totalValue,
        currency: currency,
      );
    });
    if (!context.mounted) return;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings['printSuccess'] as String? ?? 'Printed'),
        ),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${strings['printFailed'] as String? ?? 'Print failed'}: $e',
          ),
        ),
      );
    }
  }
}

enum _OrderType { hall, takeaway }

class _PrintOptions {
  final String name;
  final _OrderType orderType;

  const _PrintOptions({required this.name, required this.orderType});
}

Future<_PrintOptions?> _promptPrintOptions(
  BuildContext context,
  Map<String, dynamic> strings,
) async {
  final controller = TextEditingController();
  _OrderType? selectedType;
  String? error;
  final result = await showDialog<_PrintOptions>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(strings['enterCustomerName'] as String? ?? 'Customer name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText:
                    strings['customerNameHint'] as String? ?? 'Receipt for...',
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                strings['orderType'] as String? ?? 'Order type',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            RadioGroup<_OrderType>(
              groupValue: selectedType,
              onChanged: (value) {
                setState(() {
                  selectedType = value;
                  error = null;
                });
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<_OrderType>(
                    value: _OrderType.hall,
                    title: Text(strings['dineIn'] as String? ?? 'Hall'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  RadioListTile<_OrderType>(
                    value: _OrderType.takeaway,
                    title: Text(strings['takeaway'] as String? ?? 'Takeaway'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  error!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (selectedType == null) {
                setState(() {
                  error =
                      strings['selectOrderType'] as String? ??
                      'Please choose order type';
                });
                return;
              }
              Navigator.pop(
                context,
                _PrintOptions(
                  name: controller.text.trim(),
                  orderType: selectedType!,
                ),
              );
            },
            child: Text(strings['printReceipt'] as String? ?? 'Print'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  return result;
}

Future<PrinterSettings?> _promptPrinterSettings(
  BuildContext context,
  Map<String, dynamic> strings,
) async {
  final stored = PosPrinterService.instance.loadSettings();
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) =>
        PrinterSettingsDialog(initialSettings: stored, strings: strings),
  );
  if (saved == true) {
    return PosPrinterService.instance.loadSettings();
  }
  return null;
}

Future<T> _runWithProgress<T>(
  BuildContext context,
  String label,
  Future<T> Function() action,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      content: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label)),
        ],
      ),
    ),
  );
  try {
    return await action();
  } finally {
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
}

class _CartDock extends StatelessWidget {
  final String totalLabel;
  final String total;
  final String currency;
  final int count;
  final VoidCallback onTap;

  const _CartDock({
    required this.totalLabel,
    required this.total,
    required this.currency,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = math.min(screenWidth, Responsive.contentMaxWidth(context));
    final dockWidth = (maxWidth - context.rSize(24)).clamp(0.0, screenWidth);
    return SizedBox(
      width: dockWidth,
      child: Material(
        color: KetoTheme.primary,
        borderRadius: BorderRadius.circular(context.rSize(20)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.rSize(20)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.rSize(16),
              vertical: context.rSize(12),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < context.rSize(280);
                final countBadge = Container(
                  padding: EdgeInsets.all(context.rSize(10)),
                  decoration: BoxDecoration(
                    color: KetoTheme.accent,
                    borderRadius: BorderRadius.circular(context.rSize(14)),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: KetoTheme.primary,
                    ),
                  ),
                );
                final priceText = Text(
                  '$total $currency',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: KetoTheme.accent,
                    fontWeight: FontWeight.w900,
                  ),
                );

                if (isNarrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          countBadge,
                          SizedBox(width: context.rSize(12)),
                          Expanded(
                            child: Text(
                              totalLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.rSize(8)),
                      Align(alignment: Alignment.centerRight, child: priceText),
                    ],
                  );
                }

                return Row(
                  children: [
                    countBadge,
                    SizedBox(width: context.rSize(12)),
                    Expanded(
                      child: Text(
                        totalLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    priceText,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyChip extends StatelessWidget {
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _QtyChip({
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundIcon(onPressed: onRemove, icon: Icons.remove),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.rSize(8)),
          child: Text(
            '$quantity',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        _RoundIcon(onPressed: onAdd, icon: Icons.add, isPrimary: true),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final bool isPrimary;

  const _RoundIcon({
    required this.onPressed,
    required this.icon,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = context.rSize(34);
    final iconSize = size * 0.5;
    return InkResponse(
      onTap: onPressed,
      radius: context.rSize(18),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isPrimary ? KetoTheme.primary : KetoTheme.bgMain,
          borderRadius: BorderRadius.circular(context.rSize(10)),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: isPrimary ? KetoTheme.accent : KetoTheme.primary,
        ),
      ),
    );
  }
}

class _FooterBanner extends StatelessWidget {
  final String slogan;
  final String logoPath;
  final GlobalKey logoKey;
  final VoidCallback onLogoTap;
  final bool isLogoFlying;

  const _FooterBanner({
    required this.slogan,
    required this.logoPath,
    required this.logoKey,
    required this.onLogoTap,
    required this.isLogoFlying,
  });

  @override
  Widget build(BuildContext context) {
    final glow = const Color(0xFFFFD166);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(12),
        vertical: context.rSize(10),
      ),
      decoration: BoxDecoration(
        color: KetoTheme.primary,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: KetoTheme.accent.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                slogan,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color.fromARGB(255, 255, 255, 255),
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
            SizedBox(width: context.rSize(8)),
            // Logo (slightly larger & closer)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              opacity: isLogoFlying ? 0.0 : 1.0,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                scale: isLogoFlying ? 0.9 : 1.0,
                child: GestureDetector(
                  onTap: onLogoTap,
                  child: Container(
                    key: logoKey,
                    width: context.rSize(52),
                    height: context.rSize(52),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: KetoTheme.accent,
                        width: context.rSize(2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: glow.withValues(alpha: 0.12),
                          blurRadius: 12,
                          spreadRadius: 0,
                          offset: const Offset(0, 3),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            logoPath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: KetoTheme.primary,
                                child: Icon(
                                  Icons.restaurant,
                                  size: context.rSize(20),
                                  color: KetoTheme.accent,
                                ),
                              );
                            },
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(-0.35, -0.55),
                                radius: 0.8,
                                colors: [
                                  Colors.white.withValues(alpha: 0.28),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
