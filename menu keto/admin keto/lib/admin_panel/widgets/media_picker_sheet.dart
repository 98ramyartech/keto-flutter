import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import '../models/gallery_image.dart';
import '../services/gallery_service.dart';
import '../services/image_processing_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';
import 'app_image.dart';

enum _DateFilter { all, today, week, month }

class MediaPickerSheet extends StatefulWidget {
  final AppState state;
  final String? initialUrl;

  const MediaPickerSheet({super.key, required this.state, this.initialUrl});

  static Future<String?> show(
    BuildContext context, {
    required AppState state,
    String? initialUrl,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.9,
        child: MediaPickerSheet(state: state, initialUrl: initialUrl),
      ),
    );
  }

  @override
  State<MediaPickerSheet> createState() => _MediaPickerSheetState();
}

class _MediaPickerSheetState extends State<MediaPickerSheet> {
  final _picker = ImagePicker();
  final _gallery = GalleryService.instance;
  StreamSubscription<List<GalleryImage>>? _sub;

  List<GalleryImage> _images = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  String _categoryFilter = 'all';
  _DateFilter _dateFilter = _DateFilter.all;
  static const int _pageSize = 60;
  static const int _autoExpandLimit = 300;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  int _visibleCount = 0;
  bool _importedExternal = false;

  @override
  void initState() {
    super.initState();
    _visibleCount = _pageSize;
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
        _syncVisibleCount(_applyFilters(_images).length);
      });
    });
    if (!mounted) return;
    setState(() {
      _images = _gallery.images;
      _loading = false;
      _syncVisibleCount(_applyFilters(_images).length);
    });
    _gallery.prefetchAll(maxItems: _autoExpandLimit);
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = context.isNarrow;
    final gridCount = Responsive.gridCountForWidth(
      context,
      minItemWidth: 110,
      maxCount: 5,
    );
    final gridSpacing = context.rSize(12);
    final gap = context.rSize(12);
    final strings = widget.state.strings;
    final categoryOptions = _buildCategoryOptions(strings);

    final filtered = _applyFilters(_images);
    if (!_importedExternal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _importedExternal = true;
        _importExternalImages();
      });
    }
    _syncVisibleCount(filtered.length);
    final visibleImages = filtered.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleImages.isNotEmpty;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.rSize(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.image, color: KetoTheme.primary),
                const SizedBox(width: 8),
                Text(
                  strings['mediaLibrary'] as String? ?? 'Media Library',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: KetoTheme.primary,
                      ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _loading ? null : _onRefresh,
                  icon: const Icon(Icons.refresh),
                  tooltip: strings['reload'] as String? ?? 'Reload',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _FilterChip(
                  label: strings['filterCategory'] as String? ?? 'Category',
                  child: DropdownButton<String>(
                    value: _categoryFilter,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _categoryFilter = value;
                        _resetPagination();
                      });
                    },
                    items: categoryOptions,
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
                        _resetPagination();
                      });
                    },
                    items: [
                      DropdownMenuItem(
                        value: _DateFilter.all,
                        child: Text(
                          strings['filterAll'] as String? ?? 'All',
                        ),
                      ),
                      DropdownMenuItem(
                        value: _DateFilter.today,
                        child: Text(
                          strings['filterToday'] as String? ?? 'Today',
                        ),
                      ),
                      DropdownMenuItem(
                        value: _DateFilter.week,
                        child: Text(
                          strings['filterWeek'] as String? ?? 'Last 7 days',
                        ),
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
            const SizedBox(height: 12),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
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
                      : GridView.builder(
                          controller: _scrollController,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: gridCount,
                            crossAxisSpacing: gridSpacing,
                            mainAxisSpacing: gridSpacing,
                          ),
                          itemCount:
                              visibleImages.length + (showLoader ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (showLoader && index == visibleImages.length) {
                              return const Center(
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              );
                            }
                            final image = visibleImages[index];
                            return _MediaTile(
                              image: image,
                              isSelected: image.dataUri == widget.initialUrl,
                              onTap: () => Navigator.pop(
                                context,
                                image.dataUri,
                              ),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 12),
            if (isCompact) ...[
              OutlinedButton.icon(
                onPressed: _uploading ? null : _promptUrl,
                icon: const Icon(Icons.link),
                label: Text(strings['pasteUrl'] as String? ?? 'Paste URL'),
              ),
              SizedBox(height: gap),
              FilledButton.icon(
                onPressed: _uploading ? null : _pickFromDevice,
                icon: _uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.photo_library),
                label: Text(
                  _uploading
                      ? (strings['uploading'] as String? ?? 'Uploading...')
                      : (strings['uploadImage'] as String? ??
                          'Upload Image'),
                ),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _uploading ? null : _promptUrl,
                      icon: const Icon(Icons.link),
                      label: Text(strings['pasteUrl'] as String? ?? 'Paste URL'),
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _uploading ? null : _pickFromDevice,
                      icon: _uploading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.photo_library),
                      label: Text(
                        _uploading
                            ? (strings['uploading'] as String? ??
                                'Uploading...')
                            : (strings['uploadImage'] as String? ??
                                'Upload Image'),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<DropdownMenuItem<String>> _buildCategoryOptions(
    Map<String, dynamic> strings,
  ) {
    final lang = widget.state.language;
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: 'all',
        child: Text(strings['filterAll'] as String? ?? 'All'),
      ),
    ];
    for (final category in widget.state.categories) {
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

  Future<void> _importExternalImages() async {
    final state = widget.state;
    final urls = <String>{
      for (final item in state.items) item.image,
      for (final category in state.categories) category.image,
      for (final section in state.sections) section.image,
      for (final profile in state.profiles) profile.image,
    };
    await _gallery.importExternalImages(urls);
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
    if (totalCount <= _autoExpandLimit) {
      _visibleCount = totalCount;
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
    setState(() => _isLoadingMore = true);
    await _gallery.loadMoreRemote();
    final updatedTotal = _applyFilters(_images).length;
    if (_visibleCount >= updatedTotal) {
      if (mounted) setState(() => _isLoadingMore = false);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    setState(() {
      final next = _visibleCount + _pageSize;
      _visibleCount = next > updatedTotal ? updatedTotal : next;
      _isLoadingMore = false;
    });
  }

  Future<void> _onRefresh() async {
    setState(() => _loading = true);
    await _gallery.refreshRemote();
    if (!mounted) return;
    setState(() => _loading = false);
    _gallery.prefetchAll(maxItems: _autoExpandLimit);
  }

  Future<void> _promptUrl() async {
    final controller = TextEditingController(text: widget.initialUrl ?? '');
    final strings = widget.state.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings['imageUrlTitle'] as String? ?? 'Image URL'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: strings['imageUrlHint'] as String? ??
                'https://example.com/image.jpg',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings['select'] as String? ?? 'Select'),
          ),
        ],
      ),
    );
    final url = controller.text.trim();
    controller.dispose();
    if (confirmed != true || url.isEmpty) return;
    await _importFromUrl(url);
  }

  Future<void> _importFromUrl(String url) async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final bundle = NetworkAssetBundle(Uri.parse(url));
      final data = await bundle.load(url);
      final bytes = data.buffer.asUint8List();
      final processed =
          ImageProcessingService.instance.processBytes(bytes);
      if (processed == null) return;
      if (!mounted) return;
      final shouldContinue = await _confirmWarnings(processed.warnings);
      if (!mounted || !shouldContinue) return;
      await _gallery.addImage(
        processed,
        category: _categoryFilter == 'all' ? '' : _categoryFilter,
      );
      if (!mounted) return;
      Navigator.pop(context, processed.dataUri);
    } catch (e) {
      _showError('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _pickFromDevice() async {
    try {
      setState(() {
        _uploading = true;
        _error = null;
      });
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 95,
      );
      if (file == null) {
        setState(() => _uploading = false);
        return;
      }
      final cropped = await _cropToSquare(file);
      if (cropped == null) {
        if (mounted) setState(() => _uploading = false);
        return;
      }
      final processed =
          await ImageProcessingService.instance.processPickedImage(cropped);
      if (processed == null) {
        if (mounted) {
          setState(() => _uploading = false);
          _showError(
            'Failed to process image. It might be an unsupported format.',
          );
        }
        return;
      }
      if (!mounted) return;
      final shouldContinue = await _confirmWarnings(processed.warnings);
      if (!shouldContinue) {
        if (mounted) setState(() => _uploading = false);
        return;
      }
      await _gallery.addImage(
        processed,
        category: _categoryFilter == 'all' ? '' : _categoryFilter,
      );
      if (!mounted) return;
      setState(() => _uploading = false);
      Navigator.pop(context, processed.dataUri);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = 'Upload failed: $e';
      });
    }
  }

  Future<XFile?> _cropToSquare(XFile file) async {
    try {
      final strings = widget.state.strings;
      final cropped = await ImageCropper().cropImage(
        sourcePath: file.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: strings['cropImage'] as String? ?? 'Crop',
            lockAspectRatio: true,
            initAspectRatio: CropAspectRatioPreset.square,
            aspectRatioPresets: const [CropAspectRatioPreset.square],
          ),
          IOSUiSettings(
            title: strings['cropImage'] as String? ?? 'Crop',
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
    final strings = widget.state.strings;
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

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
    });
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

class _MediaTile extends StatelessWidget {
  final GalleryImage image;
  final bool isSelected;
  final VoidCallback onTap;

  const _MediaTile({
    required this.image,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tileCache = context.rSize(150).round();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppImage(
                source: image.dataUri,
                fit: BoxFit.cover,
                cacheWidth: tileCache,
                cacheHeight: tileCache,
                placeholder: Container(
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(Icons.image, color: Colors.grey),
                ),
                errorWidget: Container(
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? KetoTheme.primary
                      : Colors.black.withValues(alpha: 0.08),
                  width: isSelected ? 2 : 1,
                ),
              ),
            ),
          ),
          if (isSelected)
            PositionedDirectional(
              top: 8,
              end: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: KetoTheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  size: 16,
                  color: KetoTheme.accent,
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
  }
}
