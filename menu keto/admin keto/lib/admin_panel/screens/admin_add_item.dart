import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/app_image.dart';
import '../widgets/media_picker_sheet.dart';
import '../utils/responsive.dart';

class AdminAddItemScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminAddItemScreen({super.key, required this.strings});

  @override
  State<AdminAddItemScreen> createState() => _AdminAddItemScreenState();
}

class _AdminAddItemScreenState extends State<AdminAddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  Language _activeLang = Language.ku;

  String? _categoryId;
  double _price = 0;
  String _image = '';
  final String _emoji = '';

  final Map<Language, Map<String, String>> _translations = {
    Language.ku: {'name': '', 'description': '', 'ingredients': ''},
    Language.ar: {'name': '', 'description': '', 'ingredients': ''},
    Language.fa: {'name': '', 'description': '', 'ingredients': ''},
    Language.en: {'name': '', 'description': '', 'ingredients': ''},
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final categories = state.categories;
    final isCompact = context.isNarrow;
    final gap = context.rSize(12);
    final screen = MediaQuery.sizeOf(context);
    final imageHeight = (screen.height * 0.28).clamp(
      context.rSize(200),
      context.rSize(320),
    );

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.strings['addItem'] as String? ?? 'Add Food Item',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: KetoTheme.primary,
              ),
            ),
            SizedBox(height: context.rSize(32)),

            // Image Selection (coffee theme)
            GestureDetector(
              onTap: () => _selectImage(state),
              child: Container(
                width: double.infinity,
                height: imageHeight,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF3E2723), // dark brown
                      Color(0xFF5D4037), // medium brown
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(context.rSize(24)),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.4),
                    width: context.rSize(2),
                  ),
                ),
                child: _image.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.camera_alt,
                              size: 48,
                              color: Colors.white,
                            ),
                            SizedBox(height: context.rSize(8)),
                            Text(
                              widget.strings['chooseImage'] as String? ??
                                  'Choose Image',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(
                          context.rSize(24),
                        ),
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            Colors.black26,
                            BlendMode.darken,
                          ),
                          child: AppImage(
                            source: _image,
                            fit: BoxFit.cover,
                            placeholder: Container(color: Colors.brown.shade50),
                            errorWidget:
                                Container(color: Colors.brown.shade50),
                          ),
                        ),
                      ),
              ),
            ),
            SizedBox(height: context.rSize(12)),
            if (isCompact) ...[
              OutlinedButton.icon(
                onPressed: () => _selectImage(state),
                icon: const Icon(Icons.image),
                label: Text(
                  widget.strings['uploadImage'] as String? ?? 'Upload Image',
                ),
              ),
              SizedBox(height: gap),
              OutlinedButton.icon(
                onPressed: () => _promptImageUrl(),
                icon: const Icon(Icons.link),
                label: const Text('Paste URL'),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _selectImage(state),
                      icon: const Icon(Icons.image),
                      label: Text(
                        widget.strings['uploadImage'] as String? ??
                            'Upload Image',
                      ),
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _promptImageUrl(),
                      icon: const Icon(Icons.link),
                      label: const Text('Paste URL'),
                    ),
                  ),
                ],
              ),
            SizedBox(height: context.rSize(32)),

            // Price and Category
            if (isCompact) ...[
              TextFormField(
                decoration: InputDecoration(
                  labelText:
                      widget.strings['itemPrice'] as String? ?? 'Price (IQD)',
                  prefixIcon: const Icon(Icons.attach_money),
                  filled: true,
                  fillColor: Colors.brown.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) =>
                    setState(() => _price = double.tryParse(value) ?? 0),
              ),
              SizedBox(height: gap),
              DropdownButtonFormField<String?>(
                decoration: InputDecoration(
                  labelText:
                      widget.strings['selectCategory'] as String? ?? 'Category',
                  filled: true,
                  fillColor: Colors.brown.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                initialValue: _categoryId,
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      widget.strings['selectCategory'] as String? ??
                          'Select Category',
                    ),
                  ),
                  ...categories.map(
                    (cat) => DropdownMenuItem<String?>(
                      value: cat.id,
                      child: Text(cat.label(state.language)),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: InputDecoration(
                        labelText:
                            widget.strings['itemPrice'] as String? ??
                            'Price (IQD)',
                        prefixIcon: const Icon(Icons.attach_money),
                        filled: true,
                        fillColor: Colors.brown.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) =>
                          setState(() => _price = double.tryParse(value) ?? 0),
                    ),
                  ),
                  SizedBox(width: context.rSize(16)),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      decoration: InputDecoration(
                        labelText:
                            widget.strings['selectCategory'] as String? ??
                            'Category',
                        filled: true,
                        fillColor: Colors.brown.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      initialValue: _categoryId,
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            widget.strings['selectCategory'] as String? ??
                                'Select Category',
                          ),
                        ),
                        ...categories.map(
                          (cat) => DropdownMenuItem<String?>(
                            value: cat.id,
                            child: Text(cat.label(state.language)),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ),
                ],
              ),
            SizedBox(height: context.rSize(32)),

            // Language Tabs (coffee themed)
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5EFE8), // light coffee
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.brown.shade200,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < context.rSize(360);
                  final tabs = [
                    _buildLangTab(Language.ku, 'کوردی', expanded: !isNarrow),
                    _buildLangTab(Language.ar, 'عربي', expanded: !isNarrow),
                    _buildLangTab(Language.fa, 'فارسی', expanded: !isNarrow),
                    _buildLangTab(Language.en, 'English', expanded: !isNarrow),
                  ];
                  if (isNarrow) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rSize(6),
                      ),
                      child: Row(
                        children: [
                          for (int i = 0; i < tabs.length; i++) ...[
                            tabs[i],
                            if (i < tabs.length - 1)
                              SizedBox(width: context.rSize(6)),
                          ],
                        ],
                      ),
                    );
                  }
                  return Row(children: tabs);
                },
              ),
            ),
            SizedBox(height: context.rSize(24)),

            // Translation Fields
            TextFormField(
              decoration: InputDecoration(
                labelText: widget.strings['itemName'] as String? ?? 'Item Name',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (value) =>
                  setState(() => _translations[_activeLang]!['name'] = value),
              validator: (value) =>
                  _activeLang == Language.ku && (value?.isEmpty ?? true)
                  ? 'Kurdish name is required'
                  : null,
            ),
            SizedBox(height: context.rSize(16)),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Description',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: (value) => setState(
                () => _translations[_activeLang]!['description'] = value,
              ),
            ),
            SizedBox(height: context.rSize(16)),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Ingredients',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: (value) => setState(
                () => _translations[_activeLang]!['ingredients'] = value,
              ),
            ),
            SizedBox(height: context.rSize(32)),

            // Save Button
            if (isCompact) ...[
              OutlinedButton(
                onPressed: () => state.setAdminView(AdminView.items),
                child: Text(
                  widget.strings['cancel'] as String? ?? 'Cancel',
                ),
              ),
              SizedBox(height: gap),
              FilledButton(
                onPressed: _handleSave,
                child: Text(widget.strings['save'] as String? ?? 'Save'),
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => state.setAdminView(AdminView.items),
                      child: Text(
                        widget.strings['cancel'] as String? ?? 'Cancel',
                      ),
                    ),
                  ),
                  SizedBox(width: context.rSize(16)),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _handleSave,
                      child: Text(widget.strings['save'] as String? ?? 'Save'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLangTab(Language lang, String label, {bool expanded = true}) {
    final isActive = _activeLang == lang;
    final tab = InkWell(
      onTap: () => setState(() => _activeLang = lang),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.rSize(12)),
        decoration: BoxDecoration(
          color: isActive ? KetoTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isActive ? KetoTheme.accent : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
    if (expanded) {
      return Expanded(child: tab);
    }
    return SizedBox(width: context.rSize(96), child: tab);
  }

  Future<void> _promptImageUrl() async {
    final controller = TextEditingController(text: _image);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Image URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://example.com/image.jpg',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.strings['save'] as String? ?? 'Save'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _image = controller.text.trim());
    }
    controller.dispose();
  }

  Future<void> _selectImage(AppState state) async {
    final selected = await MediaPickerSheet.show(
      context,
      state: state,
      initialUrl: _image,
    );
    if (selected != null && mounted) {
      setState(() => _image = selected);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.strings['fillAllFields'] as String? ??
                'Please fill all fields',
          ),
        ),
      );
      return;
    }

    final state = context.read<AppState>();
    final order = state.nextItemOrder(_categoryId!);

    try {
      final item = MenuItem(
        id: DateTime.now().millisecondsSinceEpoch,
        categoryId: _categoryId!,
        price: _price,
        image: _image,
        emoji: _emoji.isNotEmpty ? _emoji : null,
        order: order,
        translations: _translations.map(
          (lang, data) => MapEntry(
            lang,
            ItemTranslation(
              name: data['name'] ?? '',
              description: data['description']?.isEmpty ?? true
                  ? null
                  : data['description'],
              ingredients: data['ingredients']?.isEmpty ?? true
                  ? null
                  : data['ingredients'],
            ),
          ),
        ),
      );

      await state.upsertItem(item);
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.strings['offline'] as String? ?? 'You are offline',
            ),
          ),
        );
        return;
      }
      await svc.addItem(item);
      await state.refreshRemote();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.strings['itemAdded'] as String? ?? 'Item added successfully',
          ),
        ),
      );
      state.setAdminView(AdminView.items);
    } catch (e) {
      await state.refreshRemote();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}
