import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/app_image.dart';
import '../widgets/media_picker_sheet.dart';
import '../widgets/language_tabs.dart';
import '../utils/responsive.dart';

class AdminItemsListScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  final String? initialCategoryId;
  const AdminItemsListScreen({
    super.key,
    required this.strings,
    this.initialCategoryId,
  });

  @override
  State<AdminItemsListScreen> createState() => _AdminItemsListScreenState();
}

class _AdminItemsListScreenState extends State<AdminItemsListScreen> {
  static const int _pageSize = 20;
  String _searchQuery = '';
  String? _filterCategoryId;
  final Set<int> _selectedIds = <int>{};
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _visibleCount = 0;

  @override
  void initState() {
    super.initState();
    _filterCategoryId = widget.initialCategoryId;
    _visibleCount = _pageSize;
    _scrollController.addListener(_handleScroll);
  }

  @override
  void didUpdateWidget(covariant AdminItemsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId &&
        widget.initialCategoryId != _filterCategoryId) {
      _filterCategoryId = widget.initialCategoryId;
      _resetPagination();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.items;
    final categories = state.categories;
    final isCompact = context.isNarrow;
    final useWrap = isCompact || MediaQuery.sizeOf(context).width < 760;
    final isNarrowWidth = MediaQuery.sizeOf(context).width < 520;
    final gap = context.rSize(12);
    final canManageMenu = _canManageMenu(state);

    final validFilterId = categories.any((c) => c.id == _filterCategoryId)
        ? _filterCategoryId
        : null;
    final filteredItems = items.where((item) {
      if (validFilterId != null && item.categoryId != validFilterId) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return item
          .name(state.language)
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());
    }).toList();
    final categoryOrders = {
      for (final category in categories) category.id: category.order,
    };
    filteredItems.sort((a, b) {
      final aCat = categoryOrders[a.categoryId] ?? 0;
      final bCat = categoryOrders[b.categoryId] ?? 0;
      final catOrder = aCat.compareTo(bCat);
      if (catOrder != 0) return catOrder;
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _syncVisibleCount(filteredItems.length);
    final visibleItems = filteredItems.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleItems.isNotEmpty;
    final itemsByCategory = <String, List<MenuItem>>{};
    for (final item in filteredItems) {
      itemsByCategory.putIfAbsent(item.categoryId, () => []).add(item);
    }

    final addButton = FilledButton.icon(
      onPressed: canManageMenu
          ? () => state.setAdminView(AdminView.upload)
          : null,
      icon: const Icon(Icons.add),
      label: Text(widget.strings['addProduct'] as String? ?? 'Add Product'),
    );
    final sampleButton = OutlinedButton.icon(
      onPressed: canManageMenu ? () => _handleAddSamples(state) : null,
      icon: const Icon(Icons.auto_awesome_outlined),
      label: Text(
        widget.strings['addSampleItems'] as String? ?? 'Add Sample Items',
      ),
    );
    final countText = Text(
      '${filteredItems.length} ${widget.strings['itemsCount'] as String? ?? 'items'}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
    );
    final filterDropdown = DropdownButtonHideUnderline(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: KetoTheme.adminSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KetoTheme.adminBorder),
        ),
        child: DropdownButton<String?>(
          value: validFilterId,
          isDense: true,
          hint: Text(
            widget.strings['categories'] as String? ?? 'All Categories',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w700,
            ),
          ),
          dropdownColor: KetoTheme.adminSurface,
          iconEnabledColor: KetoTheme.primary,
          style: const TextStyle(
            color: KetoTheme.primary,
            fontWeight: FontWeight.w800,
          ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(
                widget.strings['categories'] as String? ?? 'All Categories',
              ),
            ),
            ...categories.map(
              (cat) => DropdownMenuItem<String?>(
                value: cat.id,
                child: Text(cat.label(state.language)),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _filterCategoryId = value;
              _resetPagination();
            });
            state.setAdminItemsCategory(value);
          },
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        if (useWrap) ...[
          Text(
            widget.strings['allItems'] as String? ?? 'All Items',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: KetoTheme.primary,
            ),
          ),
          SizedBox(height: gap),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [addButton, sampleButton, countText],
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.strings['allItems'] as String? ?? 'All Items',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KetoTheme.primary,
                  ),
                ),
              ),
              SizedBox(width: gap),
              addButton,
              SizedBox(width: gap),
              sampleButton,
              SizedBox(width: gap),
              Flexible(child: countText),
            ],
          ),
        SizedBox(height: context.rSize(24)),

        // Search and Filter
        if (isCompact) ...[
          TextField(
            decoration: InputDecoration(
              hintText: widget.strings['search'] as String? ?? 'Search...',
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
                _resetPagination();
              });
            },
          ),
          SizedBox(height: gap),
          filterDropdown,
        ] else
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText:
                        widget.strings['search'] as String? ?? 'Search...',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                      _resetPagination();
                    });
                  },
                ),
              ),
              SizedBox(width: context.rSize(16)),
              filterDropdown,
            ],
          ),
        SizedBox(height: context.rSize(16)),

        // Bulk actions
        if (_selectedIds.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: context.rSize(8)),
            child: isNarrowWidth
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selectedIds.length} selected',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      SizedBox(height: context.rSize(8)),
                      Wrap(
                        spacing: context.rSize(8),
                        runSpacing: context.rSize(8),
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (canManageMenu)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _confirmBulkDelete(state, filteredItems),
                              icon: const Icon(
                                Icons.delete_forever,
                                color: Colors.red,
                              ),
                              label: const Text('Delete selected'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Clear selection',
                            onPressed: () => setState(_selectedIds.clear),
                            icon: const Icon(Icons.clear_all),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Text(
                        '${_selectedIds.length} selected',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 12),
                      if (canManageMenu)
                        OutlinedButton.icon(
                          onPressed: () =>
                              _confirmBulkDelete(state, filteredItems),
                          icon: const Icon(
                            Icons.delete_forever,
                            color: Colors.red,
                          ),
                          label: const Text('Delete selected'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Clear selection',
                        onPressed: () => setState(_selectedIds.clear),
                        icon: const Icon(Icons.clear_all),
                      ),
                    ],
                  ),
          ),
        SizedBox(height: context.rSize(8)),

        // Items List
        Expanded(
          child: filteredItems.isEmpty
              ? Center(
                  child: Text(
                    widget.strings['noItems'] as String? ?? 'No items found',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  itemCount: visibleItems.length + (showLoader ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (showLoader && index == visibleItems.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: context.rSize(12),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final item = visibleItems[index];
                    final category = categories.firstWhere(
                      (c) => c.id == item.categoryId,
                      orElse: () => categories.first,
                    );
                    final categoryItems =
                        itemsByCategory[item.categoryId] ?? const [];
                    final itemIndex = categoryItems.indexWhere(
                      (i) => i.id == item.id,
                    );
                    final canMoveUp = itemIndex > 0;
                    final canMoveDown =
                        itemIndex != -1 && itemIndex < categoryItems.length - 1;
                    final imageSize = context.rSize(
                      isNarrowWidth ? 44 : 48,
                    );
                    final imageThumb = item.image.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(
                              context.rSize(6),
                            ),
                            child: AppImage(
                              source: item.image,
                              width: imageSize,
                              height: imageSize,
                              fit: BoxFit.cover,
                              placeholder: Container(
                                width: imageSize,
                                height: imageSize,
                                color: KetoTheme.adminShell,
                                child: const Icon(
                                  Icons.image,
                                  size: 20,
                                ),
                              ),
                              errorWidget: Container(
                                width: imageSize,
                                height: imageSize,
                                color: KetoTheme.adminShell,
                                child: const Icon(
                                  Icons.image,
                                  size: 20,
                                ),
                              ),
                            ),
                          )
                        : Container(
                            width: imageSize,
                            height: imageSize,
                            decoration: BoxDecoration(
                              color: KetoTheme.adminShell,
                              borderRadius: BorderRadius.circular(
                                context.rSize(6),
                              ),
                            ),
                            child: const Icon(
                              Icons.restaurant,
                              size: 20,
                            ),
                          );

                    return Card(
                      color: KetoTheme.adminSurface,
                      surfaceTintColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: KetoTheme.adminBorder),
                      ),
                      margin: EdgeInsets.only(
                        bottom: context.rSize(6),
                      ), // Reduced margin
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rSize(10),
                          vertical: context.rSize(8),
                        ),
                        child: isNarrowWidth
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Checkbox(
                                        value: _selectedIds.contains(item.id),
                                        onChanged: (value) {
                                          setState(() {
                                            if (value == true) {
                                              _selectedIds.add(item.id);
                                            } else {
                                              _selectedIds.remove(item.id);
                                            }
                                          });
                                        },
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      SizedBox(width: context.rSize(4)),
                                      imageThumb,
                                      SizedBox(width: context.rSize(8)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name(state.language),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            SizedBox(
                                              height: context.rSize(4),
                                            ),
                                            Text(
                                              category.label(state.language),
                                            ),
                                            Text(
                                              '${state.formatCurrency(item.price)} ${widget.strings['currency'] as String? ?? 'IQD'}',
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: context.rSize(6)),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.keyboard_arrow_up,
                                        ),
                                        onPressed: canManageMenu && canMoveUp
                                            ? () => state.moveMenuItem(
                                                  item.id,
                                                  -1,
                                                )
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down,
                                        ),
                                        onPressed: canManageMenu && canMoveDown
                                            ? () => state.moveMenuItem(
                                                  item.id,
                                                  1,
                                                )
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: canManageMenu
                                            ? () => _openEdit(item, state)
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: canManageMenu
                                            ? () => _confirmDelete(item, state)
                                            : null,
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Checkbox(
                                    value: _selectedIds.contains(item.id),
                                    onChanged: (value) {
                                      setState(() {
                                        if (value == true) {
                                          _selectedIds.add(item.id);
                                        } else {
                                          _selectedIds.remove(item.id);
                                        }
                                      });
                                    },
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  SizedBox(width: context.rSize(6)),
                                  imageThumb,
                                  SizedBox(width: context.rSize(10)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name(state.language),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(category.label(state.language)),
                                        Text(
                                          '${state.formatCurrency(item.price)} ${widget.strings['currency'] as String? ?? 'IQD'}',
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.keyboard_arrow_up,
                                        ),
                                        onPressed: canManageMenu && canMoveUp
                                            ? () => state.moveMenuItem(
                                                  item.id,
                                                  -1,
                                                )
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down,
                                        ),
                                        onPressed: canManageMenu && canMoveDown
                                            ? () => state.moveMenuItem(
                                                  item.id,
                                                  1,
                                                )
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: canManageMenu
                                            ? () => _openEdit(item, state)
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: canManageMenu
                                            ? () => _confirmDelete(item, state)
                                            : null,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _handleAddSamples(AppState state) async {
    final added = await state.addSampleItems();
    if (!mounted) return;
    final label = added == 0
        ? (widget.strings['sampleAlreadyAdded'] as String? ??
              'Samples already added')
        : (widget.strings['sampleAdded'] as String? ?? 'Samples added');
    final suffix = added == 0 ? '' : ' ($added)';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label$suffix')));
  }

  Future<void> _confirmDelete(MenuItem item, AppState state) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text(
          '${widget.strings['deleteConfirm'] as String? ?? 'Are you sure?'} ${item.name(state.language)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(widget.strings['delete'] as String? ?? 'Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await state.removeItem(item.id);
      try {
        final svc = FirebaseService.instance;
        final ready = await svc.ensureReady();
        if (!ready) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  widget.strings['offline'] as String? ?? 'You are offline',
                ),
              ),
            );
          }
          return;
        }
        await svc.deleteItem(item.id);
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Item deleted')));
        }
      } catch (e) {
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _confirmBulkDelete(
    AppState state,
    List<MenuItem> visibleItems,
  ) async {
    if (_selectedIds.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text('Delete ${_selectedIds.length} selected items?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(widget.strings['delete'] as String? ?? 'Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final svc = FirebaseService.instance;
    for (final id in _selectedIds.toList()) {
      await state.removeItem(id);
      try {
        final ready = await svc.ensureReady();
        if (ready) {
          await svc.deleteItem(id);
        }
      } catch (_) {
        // ignore per-item errors, overall refresh below
      }
    }
    await state.refreshRemote();
    if (mounted) {
      setState(_selectedIds.clear);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selected items deleted')));
    }
  }

  bool _canManageMenu(AppState state) {
    final profile = state.currentAdminProfile;
    if (profile == null) return true;
    final cfg = state.roleConfigs[profile.role];
    if (cfg == null) return true;
    return cfg.permissions.manageMenu;
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  void _resetPagination() {
    _visibleCount = _pageSize;
    _isLoadingMore = false;
  }

  void _syncVisibleCount(int totalCount) {
    if (totalCount == 0) {
      _visibleCount = 0;
      _isLoadingMore = false;
      return;
    }
    if (_visibleCount == 0) {
      _visibleCount = totalCount < _pageSize ? totalCount : _pageSize;
    } else if (_visibleCount > totalCount) {
      _visibleCount = totalCount;
      _isLoadingMore = false;
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    final state = context.read<AppState>();
    final items = state.items;
    final categories = state.categories;
    final validFilterId = categories.any((c) => c.id == _filterCategoryId)
        ? _filterCategoryId
        : null;
    final totalCount = items.where((item) {
      if (validFilterId != null && item.categoryId != validFilterId) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return item
          .name(state.language)
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());
    }).length;
    if (_visibleCount >= totalCount) return;
    setState(() => _isLoadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    setState(() {
      final next = _visibleCount + _pageSize;
      _visibleCount = next > totalCount ? totalCount : next;
      _isLoadingMore = false;
    });
  }

  Future<void> _openEdit(MenuItem item, AppState state) async {
    final updated = await showDialog<MenuItem>(
      context: context,
      builder: (context) => _ItemEditorDialog(
        item: item,
        strings: widget.strings,
        categories: state.categories,
        lang: state.language,
        state: state,
      ),
    );
    if (updated == null) return;
    await state.upsertItem(updated);
    try {
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.strings['offline'] as String? ?? 'You are offline',
              ),
            ),
          );
        }
        return;
      }
      await svc.updateItem(updated.id, updated.toMap());
      await state.refreshRemote();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Item updated')));
      }
    } catch (e) {
      await state.refreshRemote();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}

class _ItemEditorDialog extends StatefulWidget {
  final MenuItem item;
  final Map<String, dynamic> strings;
  final List<Category> categories;
  final Language lang;
  final AppState state;

  const _ItemEditorDialog({
    required this.item,
    required this.strings,
    required this.categories,
    required this.lang,
    required this.state,
  });

  @override
  State<_ItemEditorDialog> createState() => _ItemEditorDialogState();
}

class _ItemEditorDialogState extends State<_ItemEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _categoryId;
  late double _price;
  late String _image;
  late String _emoji;
  late int _order;
  final Map<Language, TextEditingController> _nameControllers = {};
  final Map<Language, TextEditingController> _descControllers = {};
  final Map<Language, TextEditingController> _ingControllers = {};

  @override
  void initState() {
    super.initState();
    _categoryId = widget.item.categoryId;
    _price = widget.item.price;
    _image = widget.item.image;
    _emoji = widget.item.emoji ?? '';
    _order = widget.item.order;
    for (final lang in Language.values) {
      _nameControllers[lang] = TextEditingController(
        text: widget.item.translations[lang]?.name ?? '',
      );
      _descControllers[lang] = TextEditingController(
        text: widget.item.translations[lang]?.description ?? '',
      );
      _ingControllers[lang] = TextEditingController(
        text: widget.item.translations[lang]?.ingredients ?? '',
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _nameControllers.values) {
      controller.dispose();
    }
    for (final controller in _descControllers.values) {
      controller.dispose();
    }
    for (final controller in _ingControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.strings['edit'] as String? ?? 'Edit Item'),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 520),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: _price.toStringAsFixed(0),
                  decoration: InputDecoration(
                    labelText:
                        widget.strings['itemPrice'] as String? ?? 'Price',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    _price = double.tryParse(value) ?? _price;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _categoryId,
                  decoration: InputDecoration(
                    labelText:
                        widget.strings['selectCategory'] as String? ??
                        'Category',
                  ),
                  items: widget.categories
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat.id,
                          child: Text(cat.label(widget.lang)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _categoryId = value);
                  },
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _selectImage,
                  child: Container(
                    height: context.rSize(140),
                    decoration: BoxDecoration(
                      color: KetoTheme.adminShell,
                      borderRadius: BorderRadius.circular(context.rSize(12)),
                      border: Border.all(color: KetoTheme.adminBorder),
                    ),
                    child: _image.isEmpty
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.add_photo_alternate_outlined),
                              SizedBox(height: 6),
                              Text('Select image'),
                            ],
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(
                              context.rSize(12),
                            ),
                            child: AppImage(
                              source: _image,
                              fit: BoxFit.cover,
                              placeholder: Container(
                                color: KetoTheme.adminShell,
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image),
                              ),
                              errorWidget: Container(
                                color: KetoTheme.adminShell,
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _image,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    hintText: 'https://example.com/image.jpg',
                  ),
                  onChanged: (value) => _image = value.trim(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _emoji,
                  decoration: const InputDecoration(labelText: 'Emoji'),
                  onChanged: (value) => _emoji = value,
                ),
                const SizedBox(height: 12),
                LanguageTabs(
                  children: {
                    for (final lang in Language.values)
                      lang: Column(
                        children: [
                          TextFormField(
                            controller: _nameControllers[lang],
                            decoration: InputDecoration(
                              labelText:
                                  widget.strings['itemName'] as String? ??
                                  'Item Name',
                            ),
                            validator: (value) {
                              if (lang == Language.ku &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Kurdish name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descControllers[lang],
                            decoration: const InputDecoration(
                              labelText: 'Description',
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _ingControllers[lang],
                            decoration: const InputDecoration(
                              labelText: 'Ingredients',
                            ),
                            maxLines: 2,
                          ),
                        ],
                      ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
        ),
        FilledButton(
          onPressed: _handleSave,
          child: Text(widget.strings['save'] as String? ?? 'Save'),
        ),
      ],
    );
  }

  void _handleSave() {
    if (!_formKey.currentState!.validate()) return;
    final translations = <Language, ItemTranslation>{};
    for (final lang in Language.values) {
      translations[lang] = ItemTranslation(
        name: _nameControllers[lang]!.text.trim(),
        description: _descControllers[lang]!.text.trim().isEmpty
            ? null
            : _descControllers[lang]!.text.trim(),
        ingredients: _ingControllers[lang]!.text.trim().isEmpty
            ? null
            : _ingControllers[lang]!.text.trim(),
      );
    }
    final updated = MenuItem(
      id: widget.item.id,
      categoryId: _categoryId,
      price: _price,
      image: _image,
      emoji: _emoji.isEmpty ? null : _emoji,
      order: _order,
      translations: translations,
    );
    Navigator.pop(context, updated);
  }

  Future<void> _selectImage() async {
    final selected = await MediaPickerSheet.show(
      context,
      state: widget.state,
      initialUrl: _image,
    );
    if (selected != null && mounted) {
      setState(() => _image = selected);
    }
  }
}
