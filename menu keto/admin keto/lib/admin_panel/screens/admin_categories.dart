import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../utils/slugify.dart';
import '../widgets/app_image.dart';
import '../widgets/media_picker_sheet.dart';
import '../utils/responsive.dart';

class AdminCategoriesScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminCategoriesScreen({super.key, required this.strings});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  String? _filterSectionId;
  static const int _pageSize = 50;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _visibleCount = 0;

  @override
  void initState() {
    super.initState();
    _visibleCount = _pageSize;
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().refreshRemote();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final categories = state.categories;
    final sections = state.sections;
    final itemCounts = <String, int>{};
    for (final item in state.items) {
      itemCounts[item.categoryId] = (itemCounts[item.categoryId] ?? 0) + 1;
    }
    final isCompact = context.isNarrow;
    final useWrap = isCompact || MediaQuery.sizeOf(context).width < 720;
    final gap = context.rSize(12);
    final gridCount = 1;
    final gridSpacing = context.rSize(8); // Reduced spacing
    final gridAspect = gridCount == 1
        ? 1.05
        : (gridCount <= 2 ? 0.85 : 0.95);

    final filteredCategories = _filterSectionId == null
        ? [...categories]
        : categories.where((c) => c.sectionId == _filterSectionId).toList();
    if (_filterSectionId == null && sections.isNotEmpty) {
      final sectionOrder = {
        for (var i = 0; i < sections.length; i++) sections[i].id: i,
      };
      filteredCategories.sort((a, b) {
        final aSection = sectionOrder[a.sectionId] ?? 999;
        final bSection = sectionOrder[b.sectionId] ?? 999;
        final secOrder = aSection.compareTo(bSection);
        if (secOrder != 0) return secOrder;
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    }
    final orderedCategories = filteredCategories;
    final itemsLabel = widget.strings['itemsCount'] as String? ?? 'items';
    final foodsLabel = widget.strings['foods'] as String? ?? 'Foods';
    _syncVisibleCount(filteredCategories.length);
    final visibleCategories = filteredCategories.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleCategories.isNotEmpty;
    final categoriesBySection = <String, List<Category>>{};
    for (final category in categories) {
      categoriesBySection
          .putIfAbsent(category.sectionId, () => [])
          .add(category);
    }

    final addButton = FilledButton.icon(
      onPressed: () => _openCreateCategory(context, state),
      icon: const Icon(Icons.add),
      label: Text(
        widget.strings['addNewCategory'] as String? ?? 'Add Category',
      ),
    );
    final sampleButton = OutlinedButton.icon(
      onPressed: () => _handleAddSamples(state),
      icon: const Icon(Icons.auto_awesome_outlined),
      label: Text(
        widget.strings['addSampleCategories'] as String? ??
            'Add Sample Categories',
      ),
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
          value: _filterSectionId,
          isDense: true,
          hint: Text(
            widget.strings['sectionsNavbar'] as String? ?? 'All Sections',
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
                widget.strings['sectionsNavbar'] as String? ?? 'All Sections',
              ),
            ),
            ...sections.map(
              (sec) => DropdownMenuItem<String?>(
                value: sec.id,
                child: Text(sec.label(state.language)),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _filterSectionId = value;
              _resetPagination();
            });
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
            widget.strings['categories'] as String? ?? 'Categories',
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
            children: [addButton, sampleButton, filterDropdown],
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.strings['categories'] as String? ?? 'Categories',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KetoTheme.primary,
                  ),
                ),
              ),
              addButton,
              SizedBox(width: gap),
              sampleButton,
              SizedBox(width: gap),
              filterDropdown,
            ],
          ),
        SizedBox(height: context.rSize(24)),

        // Categories Grid
        Expanded(
          child: filteredCategories.isEmpty
              ? Center(
                  child: Text(
                    'No categories found',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : GridView.builder(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: context.rSize(24)),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: gridCount,
                    crossAxisSpacing: gridSpacing,
                    mainAxisSpacing: gridSpacing,
                    childAspectRatio: gridAspect,
                  ),
                  itemCount: visibleCategories.length + (showLoader ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (showLoader && index == visibleCategories.length) {
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    final category = visibleCategories[index];
                    final section = sections.firstWhere(
                      (s) => s.id == category.sectionId,
                      orElse: () => sections.first,
                    );
                    final sectionCategories = _filterSectionId == null
                        ? (categoriesBySection[category.sectionId] ??
                            const <Category>[])
                        : orderedCategories;
                    final categoryIndex = sectionCategories.indexWhere(
                      (c) => c.id == category.id,
                    );
                    final canMoveUp = categoryIndex > 0;
                    final canMoveDown =
                        categoryIndex != -1 &&
                        categoryIndex < sectionCategories.length - 1;

                    return Card(
                      color: KetoTheme.adminSurface,
                      surfaceTintColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(context.rSize(16)),
                        side: BorderSide(color: KetoTheme.adminBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: category.image.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16),
                                    ),
                                    child: AppImage(
                                      source: category.image,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      placeholder: Container(
                                        color: KetoTheme.adminShell,
                                        child: Icon(
                                          Icons.category,
                                          size: context.rSize(48),
                                        ),
                                      ),
                                      errorWidget: Container(
                                        color: KetoTheme.adminShell,
                                        child: Icon(
                                          Icons.category,
                                          size: context.rSize(48),
                                        ),
                                      ),
                                    ),
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      color: KetoTheme.adminShell,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(16),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.category,
                                      size: context.rSize(48),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(context.rSize(12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.label(state.language),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: context.rSize(4)),
                                Text(
                                  section.label(state.language),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                SizedBox(height: context.rSize(4)),
                                Text(
                                  '${itemCounts[category.id] ?? 0} $itemsLabel',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                SizedBox(height: context.rSize(8)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: foodsLabel,
                                      icon: const Icon(
                                        Icons.list_alt,
                                        size: 20,
                                      ),
                                      onPressed: () => state
                                          .openAdminCategoryItems(category.id),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.keyboard_arrow_up,
                                        size: 20,
                                      ),
                                      onPressed: canMoveUp
                                          ? () => state.moveCategory(
                                                category.id,
                                                -1,
                                              )
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 20,
                                      ),
                                      onPressed: canMoveDown
                                          ? () => state.moveCategory(
                                                category.id,
                                                1,
                                              )
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20),
                                      onPressed: () => _openEditCategory(
                                        context,
                                        state,
                                        category,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _confirmDelete(
                                        context,
                                        category,
                                        state,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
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
    final totalCount = _filterSectionId == null
        ? context.read<AppState>().categories.length
        : context
            .read<AppState>()
            .categories
            .where((c) => c.sectionId == _filterSectionId)
            .length;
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

  Future<void> _confirmDelete(
    BuildContext context,
    Category category,
    AppState state,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text(
          '${widget.strings['deleteConfirm'] as String? ?? 'Are you sure?'} ${category.label(state.language)}',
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
      try {
        await state.removeCategory(category.id);
        final svc = FirebaseService.instance;
        final ready = await svc.ensureReady();
        if (!ready) {
          if (context.mounted) {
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
        await svc.deleteCategory(category.id);
        await state.refreshRemote();
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Category deleted')));
        }
      } catch (e) {
        await state.refreshRemote();
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  Future<void> _openCreateCategory(BuildContext context, AppState state) async {
    final category = await showDialog<Category>(
      context: context,
      builder: (context) =>
          _CategoryEditorDialog(strings: widget.strings, state: state),
    );
    if (category == null) return;
    await state.addCategory(category);
    try {
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (context.mounted) {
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
      await svc.addCategory(category);
      await state.refreshRemote();
    } catch (e) {
      await state.refreshRemote();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _openEditCategory(
    BuildContext context,
    AppState state,
    Category category,
  ) async {
    final updated = await showDialog<Category>(
      context: context,
      builder: (context) => _CategoryEditorDialog(
        strings: widget.strings,
        state: state,
        category: category,
      ),
    );
    if (updated == null) return;
    await state.updateCategory(updated);
    try {
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (context.mounted) {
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
      await svc.updateCategory(updated.id, updated.toMap());
      await state.refreshRemote();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Category updated')));
      }
    } catch (e) {
      await state.refreshRemote();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _handleAddSamples(AppState state) async {
    final added = await state.addSampleCategories();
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
}

class _CategoryEditorDialog extends StatefulWidget {
  final Map<String, dynamic> strings;
  final AppState state;
  final Category? category;

  const _CategoryEditorDialog({
    required this.strings,
    required this.state,
    this.category,
  });

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  final Map<Language, TextEditingController> _nameControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  String? _sectionId;
  String _image = '';

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    if (category != null) {
      _sectionId = category.sectionId;
      _image = category.image;
      for (final lang in Language.values) {
        _nameControllers[lang]!.text = category.translations[lang] ?? '';
      }
    } else {
      _sectionId = widget.state.sections.isNotEmpty
          ? widget.state.sections.first.id
          : null;
    }
  }

  @override
  void dispose() {
    for (final c in _nameControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.strings['categories'] as String? ?? 'Add Category'),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String?>(
                initialValue: _sectionId,
                decoration: InputDecoration(
                  labelText:
                      widget.strings['sectionsNavbar'] as String? ?? 'Section',
                ),
                items: widget.state.sections
                    .map(
                      (sec) => DropdownMenuItem<String?>(
                        value: sec.id,
                        child: Text(sec.label(widget.state.language)),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _sectionId = value),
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
              SizedBox(height: context.rSize(12)),
              ...Language.values.map(
                (lang) => Padding(
                  padding: EdgeInsets.only(bottom: context.rSize(10)),
                  child: TextField(
                    controller: _nameControllers[lang],
                    decoration: InputDecoration(
                      labelText: 'Name (${lang.code.toUpperCase()})',
                    ),
                  ),
                ),
              ),
            ],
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

  void _handleSave() {
    if (_sectionId == null || _sectionId!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select a section first')));
      return;
    }
    final isEdit = widget.category != null;
    final baseName = _nameControllers[Language.ku]!.text.trim().isNotEmpty
        ? _nameControllers[Language.ku]!.text
        : _nameControllers[Language.en]!.text;
    final id = isEdit
        ? widget.category!.id
        : slugify(baseName, prefix: 'cat');
    final translations = <Language, String>{};
    for (final entry in _nameControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        translations[entry.key] = entry.value.text.trim();
      }
    }
    if (translations.isEmpty) translations[Language.ku] = 'New Category';
    final category = Category(
      id: id,
      sectionId: _sectionId!,
      image: _image,
      translations: translations,
      order: isEdit
          ? widget.category!.order
          : widget.state.nextCategoryOrder(_sectionId!),
      isActive: isEdit ? widget.category!.isActive : true,
    );
    Navigator.pop(context, category);
  }
}
