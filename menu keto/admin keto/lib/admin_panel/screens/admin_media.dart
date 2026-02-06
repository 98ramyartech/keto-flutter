import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'package:image_cropper/image_cropper.dart';

import '../models/gallery_image.dart';
import '../models/models.dart';
import '../services/gallery_service.dart';
import '../services/image_processing_service.dart';
import '../services/firebase_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';
import '../widgets/app_image.dart';

enum _DateFilter { all, today, week, month }
enum _MediaAction { edit, delete }

class AdminMediaScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminMediaScreen({super.key, required this.strings});

  @override
  State<AdminMediaScreen> createState() => _AdminMediaScreenState();
}

class _AdminMediaScreenState extends State<AdminMediaScreen> {
  final _gallery = GalleryService.instance;
  StreamSubscription<List<GalleryImage>>? _sub;

  List<GalleryImage> _images = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  String _categoryFilter = 'all';
  _DateFilter _dateFilter = _DateFilter.all;
  static const int _prefetchLimit = 0; // 0 = unlimited
  final ScrollController _scrollController = ScrollController();
  bool _importedExternal = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _gallery.init();
    _sub?.cancel();
    _sub = _gallery.stream.listen((items) {
      if (!mounted) return;
      setState(() {
        _images = items;
      });
    });
    if (!mounted) return;
    setState(() {
      _images = _gallery.images;
      _loading = false;
    });
    _gallery.prefetchAll(maxItems: _prefetchLimit);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final strings = widget.strings;
    final title = strings['mediaLibrary'] as String? ?? 'Media Library';
    final isNarrow = MediaQuery.sizeOf(context).width < 560;
    final gridCount = isNarrow
        ? 2
        : Responsive.gridCountForWidth(
            context,
            minItemWidth: 110,
            maxCount: 6,
          );
    final gridSpacing = context.rSize(12);
    final tileCache = context.rSize(160).round();
    final filtered = _applyFilters(_images);
    final visibleImages = filtered;
    final perms = () {
      final profile = state.currentAdminProfile;
      if (profile == null) return null;
      final cfg = state.roleConfigs[profile.role];
      return cfg?.permissions;
    }();
    final canManageMedia = perms?.manageMedia ?? true;
    if (!_importedExternal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _importedExternal = true;
        _importExternalImages(state);
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isNarrow)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: KetoTheme.primary,
                    ),
              ),
              SizedBox(height: context.rSize(8)),
              Wrap(
                spacing: context.rSize(8),
                runSpacing: context.rSize(8),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    onPressed: _loading ? null : _handleRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
                  FilledButton.icon(
                    onPressed:
                        _uploading || !canManageMedia ? null : _pickFromDevice,
                    icon: _uploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _uploading
                          ? (strings['uploading'] as String? ?? 'Uploading...')
                          : (strings['uploadImage'] as String? ??
                              'Upload Image'),
                    ),
                  ),
                ],
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: KetoTheme.primary,
                      ),
                ),
              ),
              IconButton(
                onPressed: _loading ? null : _handleRefresh,
                icon: const Icon(Icons.refresh),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed:
                    _uploading || !canManageMedia ? null : _pickFromDevice,
                icon: _uploading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _uploading
                      ? (strings['uploading'] as String? ?? 'Uploading...')
                      : (strings['uploadImage'] as String? ?? 'Upload Image'),
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: context.rSize(12),
          runSpacing: context.rSize(8),
          children: [
            _FilterChip(
              label: strings['filterCategory'] as String? ?? 'Category',
              child: DropdownButton<String>(
                value: _categoryFilter,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _categoryFilter = value;
                  });
                },
                items: _buildCategoryOptions(state),
                underline: const SizedBox.shrink(),
              ),
            ),
            _FilterChip(
              label: strings['filterDate'] as String? ?? 'Date',
              child: DropdownButton<_DateFilter>(
                value: _dateFilter,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _dateFilter = value;
                  });
                },
                items: [
                  DropdownMenuItem(
                    value: _DateFilter.all,
                    child: Text(strings['filterAll'] as String? ?? 'All'),
                  ),
                  DropdownMenuItem(
                    value: _DateFilter.today,
                    child: Text(strings['filterToday'] as String? ?? 'Today'),
                  ),
                  DropdownMenuItem(
                    value: _DateFilter.week,
                    child:
                        Text(strings['filterWeek'] as String? ?? 'Last 7 days'),
                  ),
                  DropdownMenuItem(
                    value: _DateFilter.month,
                    child: Text(
                      strings['filterMonth'] as String? ?? 'Last 30 days',
                    ),
                  ),
                ],
                underline: const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Text(
                        strings['noImages'] as String? ?? 'No images found',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _handleRefresh,
                      child: GridView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.only(bottom: 24),
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: gridCount,
                          crossAxisSpacing: gridSpacing,
                          mainAxisSpacing: gridSpacing,
                        ),
                        itemCount: visibleImages.length,
                        itemBuilder: (context, index) {
                          final image = visibleImages[index];
                          return GestureDetector(
                            onTap: () => _openPreview(image),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                    child: AppImage(
                                      source: image.dataUri,
                                      fit: BoxFit.cover,
                                      cacheWidth: tileCache,
                                      cacheHeight: tileCache,
                                      placeholder: Container(
                                        color: KetoTheme.adminShell,
                                        alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.image,
                                        color: KetoTheme.primary,
                                      ),
                                    ),
                                    errorWidget: Container(
                                      color: KetoTheme.adminShell,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.broken_image,
                                        color: KetoTheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                                if (canManageMedia)
                                  PositionedDirectional(
                                    top: 6,
                                    end: 6,
                                    child: PopupMenuButton<_MediaAction>(
                                      onSelected: (action) =>
                                          _handleAction(action, image),
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          value: _MediaAction.edit,
                                          child: Text(
                                            widget.strings['edit']
                                                    as String? ??
                                                'Edit',
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: _MediaAction.delete,
                                          child: Text(
                                            widget.strings['delete']
                                                    as String? ??
                                                'Delete',
                                          ),
                                        ),
                                      ],
                                      icon: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.more_vert,
                                          size: 18,
                                          color: KetoTheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (!image.isSynced)
                                  PositionedDirectional(
                                    bottom: 8,
                                    end: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.orange,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.cloud_upload,
                                        size: 14,
                                        color: Colors.white,
                                      ),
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

  Future<void> _importExternalImages(AppState state) async {
    final urls = <String>{
      for (final item in state.items) item.image,
      for (final category in state.categories) category.image,
      for (final section in state.sections) section.image,
      for (final profile in state.profiles) profile.image,
    };
    await _gallery.importExternalImages(urls);
  }

  Future<void> _handleAction(_MediaAction action, GalleryImage image) async {
    switch (action) {
      case _MediaAction.edit:
        await _openEdit(image);
        return;
      case _MediaAction.delete:
        await _confirmDelete(image);
        return;
    }
  }

  Future<void> _openEdit(GalleryImage image) async {
    final state = context.read<AppState>();
    final updated = await showDialog<_GalleryEditResult>(
      context: context,
      builder: (context) => _EditGalleryImageDialog(
        image: image,
        categories: state.categories,
        language: state.language,
        strings: widget.strings,
        onPickReplacement: _pickReplacement,
      ),
    );
    if (updated == null) return;
    await _gallery.updateImage(updated.image);
    if (updated.oldUrl != updated.image.dataUri) {
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (ready) {
        await svc.replaceImageReferences(
          updated.oldUrl,
          updated.image.dataUri,
        );
        await state.refreshRemote();
      }
    }
  }

  Future<ProcessedImage?> _pickReplacement() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 95,
      );
      if (file == null) return null;
      final cropped = await _cropToSquare(file);
      if (cropped == null) return null;
      return ImageProcessingService.instance.processPickedImage(cropped);
    } catch (_) {
      return null;
    }
  }

  Future<void> _confirmDelete(GalleryImage image) async {
    final state = context.read<AppState>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text(
          widget.strings['deleteConfirm'] as String? ??
              'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(widget.strings['delete'] as String? ?? 'Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _gallery.deleteImage(image);
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (ready) {
      await svc.replaceImageReferences(image.dataUri, '');
      await state.refreshRemote();
    }
  }

  List<DropdownMenuItem<String>> _buildCategoryOptions(AppState state) {
    final lang = state.language;
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: 'all',
        child: Text(widget.strings['filterAll'] as String? ?? 'All'),
      ),
    ];
    for (final category in state.categories) {
      items.add(
        DropdownMenuItem(
          value: category.id,
          child: Text(category.label(lang)),
        ),
      );
    }
    return items;
  }

  List<GalleryImage> _applyFilters(List<GalleryImage> source) {
    var filtered = source;
    if (_categoryFilter != 'all') {
      filtered = filtered
          .where((image) => image.category == _categoryFilter)
          .toList();
    }
    final now = DateTime.now();
    if (_dateFilter != _DateFilter.all) {
      final threshold = () {
        switch (_dateFilter) {
          case _DateFilter.today:
            return now.subtract(const Duration(days: 1));
          case _DateFilter.week:
            return now.subtract(const Duration(days: 7));
          case _DateFilter.month:
            return now.subtract(const Duration(days: 30));
          case _DateFilter.all:
            return DateTime.fromMillisecondsSinceEpoch(0);
        }
      }();
      filtered = filtered
          .where(
            (image) => DateTime.fromMillisecondsSinceEpoch(image.createdAt)
                .isAfter(threshold),
          )
          .toList();
    }
    return filtered;
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _gallery.loadMoreRemote();
    }
  }

  Future<void> _handleRefresh() async {
    setState(() => _loading = true);
    await _gallery.refreshRemote();
    if (!mounted) return;
    setState(() => _loading = false);
    _gallery.prefetchAll(maxItems: _prefetchLimit);
  }

  Future<void> _pickFromDevice() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 95,
      );
      if (file == null) return;
      final cropped = await _cropToSquare(file);
      if (cropped == null) return;
      final processed =
          await ImageProcessingService.instance.processPickedImage(cropped);
      if (processed == null) return;
      if (!mounted) return;
      final shouldContinue = await _confirmWarnings(processed.warnings);
      if (!mounted || !shouldContinue) return;
      await _gallery.addImage(
        processed,
        category: _categoryFilter == 'all' ? '' : _categoryFilter,
      );
    } catch (e) {
      _error = 'Upload failed: $e';
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<XFile?> _cropToSquare(XFile file) async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: file.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: widget.strings['cropImage'] as String? ?? 'Crop',
            lockAspectRatio: true,
            initAspectRatio: CropAspectRatioPreset.square,
            aspectRatioPresets: const [CropAspectRatioPreset.square],
          ),
          IOSUiSettings(
            title: widget.strings['cropImage'] as String? ?? 'Crop',
            aspectRatioLockEnabled: true,
            aspectRatioPresets: const [CropAspectRatioPreset.square],
          ),
        ],
      );
      if (cropped == null) return null;
      return XFile(cropped.path);
    } catch (_) {
      return file;
    }
  }

  Future<bool> _confirmWarnings(List<String> warnings) async {
    if (warnings.isEmpty) return true;
    final strings = widget.strings;
    final message = warnings
        .map((code) => _warningLabel(code, strings))
        .join('\n');
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings['imageWarningTitle'] as String? ?? 'Image warning'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings['continue'] as String? ?? 'Continue'),
          ),
        ],
      ),
    );
    return confirm ?? true;
  }

  void _openPreview(GalleryImage image) {
    final provider = appImageProvider(image.dataUri);
    if (provider == null) return;
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: PhotoView(
            imageProvider: provider,
            backgroundDecoration:
                const BoxDecoration(color: Colors.black87),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2.5,
          ),
        ),
      ),
    );
  }

  String _warningLabel(String code, Map<String, dynamic> strings) {
    switch (code) {
      case ImageProcessingService.warningTooSmall:
        return strings['imageTooSmall'] as String? ?? 'Image is too small';
      case ImageProcessingService.warningTooLarge:
        return strings['imageTooLarge'] as String? ?? 'Image is too large';
      case ImageProcessingService.warningUnsupported:
        return strings['imageUnsupported'] as String? ??
            'Image format not supported';
      case ImageProcessingService.warningNotSquare:
        return strings['imageNotSquare'] as String? ??
            'Please crop the image to 1:1.';
      default:
        return code;
    }
  }
}

class _GalleryEditResult {
  final String oldUrl;
  final GalleryImage image;

  const _GalleryEditResult({required this.oldUrl, required this.image});
}

class _EditGalleryImageDialog extends StatefulWidget {
  final GalleryImage image;
  final List<Category> categories;
  final Language language;
  final Map<String, dynamic> strings;
  final Future<ProcessedImage?> Function() onPickReplacement;

  const _EditGalleryImageDialog({
    required this.image,
    required this.categories,
    required this.language,
    required this.strings,
    required this.onPickReplacement,
  });

  @override
  State<_EditGalleryImageDialog> createState() =>
      _EditGalleryImageDialogState();
}

class _EditGalleryImageDialogState extends State<_EditGalleryImageDialog> {
  String _category = '';
  ProcessedImage? _replacement;

  @override
  void initState() {
    super.initState();
    _category = widget.image.category;
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final imageSource = _replacement?.dataUri ?? widget.image.dataUri;
    return AlertDialog(
      title: Text(strings['edit'] as String? ?? 'Edit'),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppImage(
                source: imageSource,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 180,
                placeholder: Container(
                  color: KetoTheme.adminShell,
                  alignment: Alignment.center,
                  child: const Icon(Icons.image),
                ),
                errorWidget: Container(
                  color: KetoTheme.adminShell,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: InputDecoration(
                labelText:
                    strings['filterCategory'] as String? ?? 'Category',
              ),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(strings['filterAll'] as String? ?? 'All'),
                ),
                ...widget.categories.map(
                  (cat) => DropdownMenuItem(
                    value: cat.id,
                    child: Text(cat.label(widget.language)),
                  ),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _category = value);
              },
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                final picked = await widget.onPickReplacement();
                if (picked == null) return;
                if (!mounted) return;
                setState(() => _replacement = picked);
              },
              icon: const Icon(Icons.image_outlined),
              label: Text(strings['changeImage'] as String? ?? 'Change Image'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings['cancel'] as String? ?? 'Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final updated = widget.image.copyWith(
              category: _category,
              dataUri: _replacement?.dataUri ?? widget.image.dataUri,
              width: _replacement?.width ?? widget.image.width,
              height: _replacement?.height ?? widget.image.height,
              byteSize: _replacement?.byteSize ?? widget.image.byteSize,
            );
            Navigator.pop(
              context,
              _GalleryEditResult(oldUrl: widget.image.dataUri, image: updated),
            );
          },
          child: Text(strings['save'] as String? ?? 'Save'),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final Widget child;

  const _FilterChip({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(12),
        vertical: context.rSize(6),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(context.rSize(14)),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: KetoTheme.primary,
            ),
          ),
          SizedBox(width: context.rSize(8)),
          child,
        ],
      ),
    );
  }
}
