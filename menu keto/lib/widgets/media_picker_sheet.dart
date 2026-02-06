import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

import '../state/app_state.dart';
import '../theme.dart';
import '../utils/media_library.dart';
import '../utils/responsive.dart';
import 'app_image.dart';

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
        heightFactor: 0.85,
        child: MediaPickerSheet(state: state, initialUrl: initialUrl),
      ),
    );
  }

  @override
  State<MediaPickerSheet> createState() => _MediaPickerSheetState();
}

class _MediaPickerSheetState extends State<MediaPickerSheet> {
  final _picker = ImagePicker();
  List<String> _images = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  static const int _squareSize = 512;
  static const int _jpegQuality = 80;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final known = collectKnownImages(widget.state);
    setState(() {
      _images = known;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = context.isNarrow;
    final strings = widget.state.strings;
    final mediaLibraryLabel = strings['mediaLibrary'] as String;
    final reloadLabel = strings['reload'] as String;
    final noImagesLabel = strings['noImages'] as String;
    final pasteUrlLabel = strings['pasteUrl'] as String;
    final uploadingLabel = strings['uploading'] as String;
    final pickFromDeviceLabel = strings['pickFromDevice'] as String;
    final gridCount = Responsive.gridCountForWidth(
      context,
      minItemWidth: 110,
      maxCount: 5,
    );
    final gridSpacing = context.rSize(12);
    final gap = context.rSize(12);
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
                  mediaLibraryLabel,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KetoTheme.primary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _loading ? null : _onRefresh,
                  icon: const Icon(Icons.refresh),
                  tooltip: reloadLabel,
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
                  : _images.isEmpty
                  ? Center(
                      child: Text(
                        noImagesLabel,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridCount,
                        crossAxisSpacing: gridSpacing,
                        mainAxisSpacing: gridSpacing,
                      ),
                      itemCount: _images.length,
                      itemBuilder: (context, index) {
                        final url = _images[index];
                        return _MediaTile(
                          url: url,
                          isSelected: url == widget.initialUrl,
                          onTap: () => Navigator.pop(context, url),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            if (isCompact) ...[
              OutlinedButton.icon(
                onPressed: _uploading ? null : _promptUrl,
                icon: const Icon(Icons.link),
                label: Text(pasteUrlLabel),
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
                  _uploading ? uploadingLabel : pickFromDeviceLabel,
                ),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _uploading ? null : _promptUrl,
                      icon: const Icon(Icons.link),
                      label: Text(pasteUrlLabel),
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
                        _uploading ? uploadingLabel : pickFromDeviceLabel,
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

  Future<void> _onRefresh() async {
    setState(() {
      _images = {...collectKnownImages(widget.state), ..._images}.toList();
      _loading = false;
    });
  }

  Future<void> _promptUrl() async {
    final strings = widget.state.strings;
    final controller = TextEditingController(text: widget.initialUrl ?? '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings['imageUrlTitle'] as String),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: strings['imageUrlHint'] as String,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings['cancel'] as String),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings['select'] as String),
          ),
        ],
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      final url = controller.text.trim();
      if (!mounted) return;
      setState(() {
        _images = {..._images, url}.toList();
      });
      if (mounted) Navigator.pop(context, url);
    }
    controller.dispose();
  }

  Future<void> _pickFromDevice() async {
    try {
      setState(() {
        _uploading = true;
        _error = null;
      });
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (file == null) {
        setState(() => _uploading = false);
        return;
      }
      final bytes = await file.readAsBytes();
      final prepared = _prepareImage(bytes, file.name);
      final url = _toDataUri(prepared.bytes, prepared.contentType);
      if (!mounted) return;
      setState(() => _uploading = false);
      setState(() {
        _images = {..._images, url}.toList();
      });
      Navigator.pop(context, url);
    } catch (e) {
      if (!mounted) return;
      final strings = widget.state.strings;
      setState(() {
        _uploading = false;
        _error = strings['uploadFailed'] as String;
      });
    }
  }

  String _toDataUri(Uint8List bytes, String contentType) {
    final encoded = base64Encode(bytes);
    return 'data:$contentType;base64,$encoded';
  }

  _PreparedImage _prepareImage(Uint8List bytes, String fileName) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      return _PreparedImage(
        bytes: bytes,
        contentType: _contentTypeForName(fileName),
        fileName: _ensureExtension(fileName, 'jpg'),
      );
    }
    final oriented = img.bakeOrientation(decoded);
    final minSide =
        oriented.width < oriented.height ? oriented.width : oriented.height;
    final offsetX = ((oriented.width - minSide) / 2).round();
    final offsetY = ((oriented.height - minSide) / 2).round();
    final cropped = img.copyCrop(
      oriented,
      x: offsetX,
      y: offsetY,
      width: minSide,
      height: minSide,
    );
    final targetSize = minSide > _squareSize ? _squareSize : minSide;
    final resized = targetSize == minSide
        ? cropped
        : img.copyResize(
            cropped,
            width: targetSize,
            height: targetSize,
            interpolation: img.Interpolation.cubic,
          );
    if (resized.hasAlpha) {
      return _PreparedImage(
        bytes: Uint8List.fromList(img.encodePng(resized)),
        contentType: 'image/png',
        fileName: _ensureExtension(fileName, 'png'),
      );
    }
    return _PreparedImage(
      bytes: Uint8List.fromList(
        img.encodeJpg(resized, quality: _jpegQuality),
      ),
      contentType: 'image/jpeg',
      fileName: _ensureExtension(fileName, 'jpg'),
    );
  }

  String _ensureExtension(String name, String extension) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 'img_${DateTime.now().millisecondsSinceEpoch}.$extension';
    }
    final dot = trimmed.lastIndexOf('.');
    if (dot <= 0) return '$trimmed.$extension';
    return '${trimmed.substring(0, dot)}.$extension';
  }

  String _contentTypeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class _PreparedImage {
  final Uint8List bytes;
  final String contentType;
  final String fileName;

  const _PreparedImage({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });
}

class _MediaTile extends StatelessWidget {
  final String url;
  final bool isSelected;
  final VoidCallback onTap;

  const _MediaTile({
    required this.url,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Positioned.fill(
                  child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppImage(
                source: url,
                fit: BoxFit.cover,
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
            Positioned(
              top: 8,
              right: 8,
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
        ],
      ),
    );
  }
}
