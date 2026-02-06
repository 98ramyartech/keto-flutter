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

class AdminSectionsScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminSectionsScreen({super.key, required this.strings});

  @override
  State<AdminSectionsScreen> createState() => _AdminSectionsScreenState();
}

class _AdminSectionsScreenState extends State<AdminSectionsScreen> {
  static const int _pageSize = 1;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _visibleCount = 0;

  @override
  void initState() {
    super.initState();
    _visibleCount = _pageSize;
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final sections = state.sections;
    final isCompact = context.isNarrow;
    final useWrap = isCompact || MediaQuery.sizeOf(context).width < 700;
    final gap = context.rSize(12);
    final orderedSections = sections;
    _syncVisibleCount(sections.length);
    final visibleSections = sections.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleSections.isNotEmpty;
    final gridCount = 1;
    final gridSpacing = context.rSize(16);
    final addButton = FilledButton.icon(
      onPressed: () => _openCreateSection(context, state),
      icon: const Icon(Icons.add),
      label: Text(
        '${widget.strings['add'] as String? ?? 'Add'} '
        '${widget.strings['sectionsNavbar'] as String? ?? 'Section'}',
      ),
    );
    final sampleButton = OutlinedButton.icon(
      onPressed: () => _handleAddSamples(state),
      icon: const Icon(Icons.auto_awesome_outlined),
      label: Text(
        widget.strings['addSampleSections'] as String? ??
            'Add Sample Sections',
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (useWrap) ...[
          Text(
            widget.strings['sectionsNavbar'] as String? ?? 'Sections',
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
            children: [addButton, sampleButton],
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.strings['sectionsNavbar'] as String? ?? 'Sections',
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
            ],
          ),
        SizedBox(height: context.rSize(16)),
      Expanded(
        child: sections.isEmpty
            ? Center(
                child: Text(
                  'No sections found',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              )
            : NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  final metrics = notification.metrics;
                  if (metrics.pixels >= metrics.maxScrollExtent - 240) {
                    _loadMore();
                  }
                  if (notification is ScrollEndNotification &&
                      metrics.maxScrollExtent == 0) {
                    _loadMore();
                  }
                  return false;
                },
                child: GridView.builder(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: context.rSize(24)),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: gridCount,
                    crossAxisSpacing: gridSpacing,
                    mainAxisSpacing: gridSpacing,
                  ),
                  itemCount: visibleSections.length + (showLoader ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (showLoader && index == visibleSections.length) {
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    final section = visibleSections[index];
                    final sectionIndex = orderedSections.indexWhere(
                      (s) => s.id == section.id,
                    );
                    final canMoveUp = sectionIndex > 0;
                    final canMoveDown =
                        sectionIndex != -1 &&
                        sectionIndex < orderedSections.length - 1;
                    return Card(
                      color: KetoTheme.adminSurface,
                      surfaceTintColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(context.rSize(16)),
                        side: BorderSide(color: KetoTheme.adminBorder),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: section.image.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16),
                                    ),
                                    child: AppImage(
                                      source: section.image,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      placeholder: Container(
                                        color: KetoTheme.adminShell,
                                        child: Icon(
                                          Icons.image,
                                          size: context.rSize(48),
                                        ),
                                      ),
                                      errorWidget: Container(
                                        color: KetoTheme.adminShell,
                                        child: Icon(
                                          Icons.image,
                                          size: context.rSize(48),
                                        ),
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: KetoTheme.adminShell,
                                    child: Icon(
                                      Icons.layers,
                                      size: context.rSize(48),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(context.rSize(12)),
                            child: Column(
                              children: [
                                Text(
                                  section.label(state.language),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: context.rSize(4),
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.keyboard_arrow_up,
                                        size: 20,
                                      ),
                                      onPressed: canMoveUp
                                          ? () => state.moveSection(
                                                section.id,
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
                                          ? () => state.moveSection(
                                                section.id,
                                                1,
                                              )
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20),
                                      onPressed: () => _openEditSection(
                                        context,
                                        state,
                                        section,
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
                                        section,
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
    final totalCount = context.read<AppState>().sections.length;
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

  Future<void> _openCreateSection(BuildContext context, AppState state) async {
    final section = await showDialog<Section>(
      context: context,
      builder: (context) =>
          _SectionEditorDialog(strings: widget.strings, state: state),
    );
    if (section == null) return;
    await state.addSection(section);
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
      await svc.addSection(section);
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

  Future<void> _openEditSection(
    BuildContext context,
    AppState state,
    Section section,
  ) async {
    final updated = await showDialog<Section>(
      context: context,
      builder: (context) => _SectionEditorDialog(
        strings: widget.strings,
        state: state,
        section: section,
      ),
    );
    if (updated == null) return;
    await state.updateSection(updated);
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
      await svc.updateSection(updated.id, updated.toMap());
      await state.refreshRemote();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Section updated')));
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
    final added = await state.addSampleSections();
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

  Future<void> _confirmDelete(
    BuildContext context,
    Section section,
    AppState state,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text(
          '${widget.strings['deleteConfirm'] as String? ?? 'Are you sure?'} ${section.label(state.language)}',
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
        await state.removeSection(section.id);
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
        await svc.deleteSection(section.id);
        await state.refreshRemote();
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Section deleted')));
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
}

class _SectionEditorDialog extends StatefulWidget {
  final Map<String, dynamic> strings;
  final AppState state;
  final Section? section;

  const _SectionEditorDialog({
    required this.strings,
    required this.state,
    this.section,
  });

  @override
  State<_SectionEditorDialog> createState() => _SectionEditorDialogState();
}

class _SectionEditorDialogState extends State<_SectionEditorDialog> {
  final Map<Language, TextEditingController> _nameControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  String _image = '';

  @override
  void initState() {
    super.initState();
    final section = widget.section;
    if (section != null) {
      _image = section.image;
      for (final lang in Language.values) {
        _nameControllers[lang]!.text = section.translations[lang] ?? '';
      }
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
    final isEdit = widget.section != null;
    final title = isEdit
        ? '${widget.strings['edit'] as String? ?? 'Edit'} '
            '${widget.strings['sectionsNavbar'] as String? ?? 'Section'}'
        : '${widget.strings['add'] as String? ?? 'Add'} '
            '${widget.strings['sectionsNavbar'] as String? ?? 'Section'}';
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                            Icon(Icons.add_a_photo_outlined),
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
              SizedBox(height: context.rSize(14)),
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
    final isEdit = widget.section != null;
    final baseName = _nameControllers[Language.ku]!.text.trim().isNotEmpty
        ? _nameControllers[Language.ku]!.text
        : _nameControllers[Language.en]!.text;
    final id = isEdit
        ? widget.section!.id
        : slugify(baseName, prefix: 'section');
    final translations = <Language, String>{};
    for (final entry in _nameControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        translations[entry.key] = entry.value.text.trim();
      }
    }
    if (translations.isEmpty) {
      if (isEdit) {
        translations.addAll(widget.section!.translations);
      } else {
        translations[Language.ku] = 'New Section';
      }
    }
    if (translations.isEmpty) {
      translations[Language.ku] = 'New Section';
    }
    final section = Section(
      id: id,
      image: _image,
      translations: translations,
      order: isEdit ? widget.section!.order : widget.state.nextSectionOrder(),
    );
    Navigator.pop(context, section);
  }
}
