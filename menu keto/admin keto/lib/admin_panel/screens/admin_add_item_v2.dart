import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../services/firebase_service.dart';
import '../theme.dart';
import '../widgets/app_image.dart';
import '../widgets/media_picker_sheet.dart';
import '../utils/responsive.dart';

class AdminAddItemScreenV2 extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminAddItemScreenV2({super.key, required this.strings});

  @override
  State<AdminAddItemScreenV2> createState() => _AdminAddItemScreenV2State();
}

class _AdminAddItemScreenV2State extends State<AdminAddItemScreenV2>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TabController _langController;

  // Form State
  String? _categoryId;
  String? _sectionId;
  double _price = 0;
  String _image = '';
  final String _emoji = '';

  final Map<Language, TextEditingController> _nameControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  final Map<Language, TextEditingController> _ingredientControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  final Map<Language, TextEditingController> _descriptionControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };

  bool _isHoveringImage = false;

  @override
  void initState() {
    super.initState();
    _langController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _langController.dispose();
    for (final controller in _nameControllers.values) {
      controller.dispose();
    }
    for (final controller in _ingredientControllers.values) {
      controller.dispose();
    }
    for (final controller in _descriptionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final state = context.watch<AppState>();
        final media = MediaQuery.sizeOf(context);
        final width = constraints.maxWidth;
        final height = media.height;
        final isWide = width >= 960;
        final isNarrow = width < 420;
        final isCompactTabs = width < 560;
        final gap = context.rSize(16);
        final contentPadding = context.rSize(isNarrow ? 12 : 20);
        final cardWidth = isWide ? (width - gap) / 2 : width;
        final imageHeight = math.min(
          320.0,
          math.max(190.0, cardWidth * 0.65),
        );
        final tabHeight = math.max(360.0, math.min(560.0, height * 0.55));

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SingleChildScrollView(
            padding: EdgeInsets.all(contentPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                SizedBox(height: context.rSize(12)),
                _buildSteps(context),
                SizedBox(height: context.rSize(24)),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildImageCard(context, state, imageHeight),
                      ),
                      SizedBox(width: gap),
                      Expanded(child: _buildPriceCard(context)),
                    ],
                  )
                else ...[
                  _buildImageCard(context, state, imageHeight),
                  SizedBox(height: gap),
                  _buildPriceCard(context),
                ],
                SizedBox(height: context.rSize(24)),
                _buildLocalizedContent(context, tabHeight, isCompactTabs),
                SizedBox(height: context.rSize(24)),
                _buildPlacementCard(context, state, isWide: width >= 720),
                SizedBox(height: context.rSize(28)),
                _buildActionButtons(context, isNarrow: isNarrow),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final title =
        widget.strings['addProduct'] as String? ??
        widget.strings['addItem'] as String? ??
        'Add Item';
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(context.rSize(12)),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                KetoTheme.primary.withValues(alpha: 0.12),
                KetoTheme.accent.withValues(alpha: 0.1),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.restaurant_menu_rounded,
            color: KetoTheme.primary,
            size: context.rSize(32),
          ),
        ),
        SizedBox(width: context.rSize(16)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: KetoTheme.primary,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Image, price, names & ingredients, then choose the section.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSteps(BuildContext context) {
    final steps = [
      _StepInfo(
        '1',
        widget.strings['uploadImage'] as String? ?? 'Image',
      ),
      _StepInfo(
        '2',
        widget.strings['itemPrice'] as String? ?? 'Price',
      ),
      _StepInfo('3', 'Names & ingredients'),
      _StepInfo(
        '4',
        widget.strings['sectionsNavbar'] as String? ?? 'Section',
      ),
    ];
    final gap = context.rSize(8);
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: steps
          .map((step) => _buildStepPill(context, step.step, step.label))
          .toList(),
    );
  }

  Widget _buildStepPill(BuildContext context, String step, String label) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(12),
        vertical: context.rSize(8),
      ),
      decoration: BoxDecoration(
        color: KetoTheme.adminShell,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: KetoTheme.adminBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: context.rSize(22),
            height: context.rSize(22),
            decoration: BoxDecoration(
              color: KetoTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              step,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(width: context.rSize(8)),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: KetoTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageCard(
    BuildContext context,
    AppState state,
    double imageHeight,
  ) {
    final uploadLabel =
        widget.strings['uploadImage'] as String? ?? 'Upload Image';
    final uploadNew = widget.strings['uploadNew'] as String? ?? 'Upload New';
    final imageUrlTitle =
        widget.strings['imageUrlTitle'] as String? ?? 'Image URL';
    return _buildSectionCard(
      context,
      icon: Icons.photo_camera_outlined,
      title: '1. $uploadLabel',
      subtitle: 'Use a clear, appetizing photo (800px+ recommended).',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => _selectImage(state),
            onHover: (val) => setState(() => _isHoveringImage = val),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: imageHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color:
                    _image.isEmpty ? const Color(0xFFF9FAFB) : Colors.black,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _isHoveringImage
                      ? KetoTheme.primary
                      : Colors.grey.shade300,
                  width: _isHoveringImage ? 2 : 1,
                ),
                boxShadow: _image.isNotEmpty && _isHoveringImage
                    ? [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [],
              ),
              child: _image.isEmpty
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 56,
                          color: _isHoveringImage
                              ? KetoTheme.primary
                              : Colors.grey.shade400,
                        ),
                        SizedBox(height: context.rSize(12)),
                        Text(
                          uploadLabel,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(source: _image, fit: BoxFit.cover),
                          if (_isHoveringImage)
                            Container(
                              color: Colors.black45,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.edit,
                                color: Colors.white,
                                size: 48,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          SizedBox(height: context.rSize(16)),
          Wrap(
            spacing: context.rSize(12),
            runSpacing: context.rSize(10),
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => _selectImage(state),
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: Text(uploadNew),
              ),
              OutlinedButton.icon(
                onPressed: _promptImageUrl,
                icon: const Icon(Icons.link, size: 18),
                label: Text(imageUrlTitle),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(BuildContext context) {
    final currency = widget.strings['currency'] as String? ?? 'IQD';
    return _buildSectionCard(
      context,
      icon: Icons.payments_outlined,
      title: '2. ${widget.strings['itemPrice'] as String? ?? 'Price'}',
      subtitle: 'Price shown to customers ($currency).',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            decoration: InputDecoration(
              labelText:
                  widget.strings['itemPrice'] as String? ?? 'Price (IQD)',
              prefixIcon: const Icon(Icons.attach_money_rounded),
              suffixText: currency,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            onChanged: (val) =>
                setState(() => _price = double.tryParse(val) ?? 0),
          ),
          SizedBox(height: context.rSize(12)),
          Text(
            'Example: 15000',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildPlacementCard(
    BuildContext context,
    AppState state, {
    required bool isWide,
  }) {
    final sections = state.sections;
    Category? selectedCategory;
    if (_categoryId != null) {
      for (final category in state.categories) {
        if (category.id == _categoryId) {
          selectedCategory = category;
          break;
        }
      }
    }
    final effectiveSectionId =
        _sectionId ??
        selectedCategory?.sectionId ??
        (sections.isNotEmpty ? sections.first.id : null);
    final filteredCategories = effectiveSectionId == null
        ? <Category>[]
        : state.categories
            .where((c) => c.sectionId == effectiveSectionId)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    final sectionValue = sections.any((s) => s.id == effectiveSectionId)
        ? effectiveSectionId
        : null;
    final categoryValue = filteredCategories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;

    final sectionDropdown = DropdownButtonFormField<String?>(
      decoration: InputDecoration(
        labelText:
            widget.strings['sectionsNavbar'] as String? ?? 'Section',
        prefixIcon: const Icon(Icons.layers_outlined),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      initialValue: sectionValue,
      items: sections
          .map(
            (section) => DropdownMenuItem(
              value: section.id,
              child: Text(section.label(state.language)),
            ),
          )
          .toList(),
      onChanged: sections.isEmpty
          ? null
          : (val) => setState(() {
                _sectionId = val;
                _categoryId = null;
              }),
    );

    final categoryDropdown = DropdownButtonFormField<String?>(
      decoration: InputDecoration(
        labelText:
            widget.strings['selectCategory'] as String? ?? 'Category',
        prefixIcon: const Icon(Icons.format_list_bulleted_rounded),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      initialValue: categoryValue,
      items: filteredCategories
          .map(
            (cat) => DropdownMenuItem(
              value: cat.id,
              child: Text(cat.label(state.language)),
            ),
          )
          .toList(),
      onChanged: filteredCategories.isEmpty
          ? null
          : (val) {
              setState(() {
                _categoryId = val;
                if (val != null) {
                  final category = filteredCategories.firstWhere(
                    (c) => c.id == val,
                    orElse: () => filteredCategories.first,
                  );
                  _sectionId = category.sectionId;
                }
              });
            },
    );

    return _buildSectionCard(
      context,
      icon: Icons.place_outlined,
      title: '4. Placement',
      subtitle: 'Choose where this item appears in the menu.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide)
            Row(
              children: [
                Expanded(child: sectionDropdown),
                SizedBox(width: context.rSize(12)),
                Expanded(child: categoryDropdown),
              ],
            )
          else ...[
            sectionDropdown,
            SizedBox(height: context.rSize(12)),
            categoryDropdown,
          ],
          if (filteredCategories.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: context.rSize(8)),
              child: Text(
                'No categories found for this section.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.rSize(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(context.rSize(10)),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        KetoTheme.primary.withValues(alpha: 0.12),
                        KetoTheme.accent.withValues(alpha: 0.12),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: KetoTheme.adminBorder),
                  ),
                  child: Icon(
                    icon,
                    size: context.rSize(20),
                    color: KetoTheme.primary,
                  ),
                ),
                SizedBox(width: context.rSize(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: context.rSize(4)),
                        Text(
                          subtitle,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rSize(16)),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildLocalizedContent(
    BuildContext context,
    double tabHeight,
    bool isCompactTabs,
  ) {
    return _buildSectionCard(
      context,
      icon: Icons.translate_outlined,
      title: '3. Names & ingredients',
      subtitle: 'Add the item name and ingredients in four languages.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(context.rSize(6)),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _langController,
              isScrollable: isCompactTabs,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              dividerColor: Colors.transparent,
              labelColor: KetoTheme.primary,
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800),
              tabs: Language.values
                  .map(
                    (lang) => _buildLangTab(context, lang, isCompactTabs),
                  )
                  .toList(),
            ),
          ),
          SizedBox(height: context.rSize(12)),
          SizedBox(
            height: tabHeight,
            child: Form(
              key: _formKey,
              child: TabBarView(
                controller: _langController,
                children: [
                  _buildLangFields(Language.ku),
                  _buildLangFields(Language.ar),
                  _buildLangFields(Language.fa),
                  _buildLangFields(Language.en),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangTab(
    BuildContext context,
    Language lang,
    bool isCompactTabs,
  ) {
    final code = lang.code.toUpperCase();
    final label = _languageName(lang);
    return Tab(
      child: Tooltip(
        message: label,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.rSize(8),
                vertical: context.rSize(4),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                code,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (!isCompactTabs) ...[
              SizedBox(width: context.rSize(6)),
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _languageName(Language lang) {
    switch (lang) {
      case Language.ku:
        return 'Kurdish';
      case Language.ar:
        return 'Arabic';
      case Language.fa:
        return 'Persian';
      case Language.en:
        return 'English';
    }
  }

  Widget _buildLangFields(Language lang) {
    final nameController = _nameControllers[lang]!;
    final ingredientController = _ingredientControllers[lang]!;
    final descriptionController = _descriptionControllers[lang]!;
    return Directionality(
      textDirection: lang.direction,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.rSize(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              key: ValueKey('name_${lang.code}'),
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Item name (${lang.code.toUpperCase()})',
                hintText: 'e.g. Delicious Burger',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              textInputAction: TextInputAction.next,
              validator: (val) =>
                  lang == Language.ku && (val?.trim().isEmpty ?? true)
                      ? 'Name required'
                      : null,
            ),
            SizedBox(height: context.rSize(16)),
            TextFormField(
              key: ValueKey('ingredients_${lang.code}'),
              controller: ingredientController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Ingredients',
                hintText: 'List main ingredients...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              textInputAction: TextInputAction.newline,
            ),
            SizedBox(height: context.rSize(8)),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.only(top: context.rSize(8)),
              title: Text(
                'Description (optional)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              children: [
                TextFormField(
                  key: ValueKey('description_${lang.code}'),
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Describe the taste, texture, etc.',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  textInputAction: TextInputAction.newline,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context, {
    required bool isNarrow,
  }) {
    final state = context.read<AppState>();

    if (isNarrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => state.setAdminView(AdminView.items),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
                foregroundColor: Colors.grey.shade700,
              ),
              child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
            ),
          ),
          SizedBox(height: context.rSize(12)),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _handleSave,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 18,
                ),
                backgroundColor: KetoTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Text(
                widget.strings['save'] as String? ?? 'Save Item',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => state.setAdminView(AdminView.items),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            foregroundColor: Colors.grey.shade700,
          ),
          child: Text(widget.strings['cancel'] as String? ?? 'Cancel'),
        ),
        SizedBox(width: context.rSize(16)),
        FilledButton.icon(
          onPressed: _handleSave,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
            backgroundColor: KetoTheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.check_rounded),
          label: Text(
            widget.strings['save'] as String? ?? 'Save Item',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // Logic Helpers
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

  Future<void> _promptImageUrl() async {
    final title = widget.strings['imageUrlTitle'] as String? ?? 'Image URL';
    final hint = widget.strings['imageUrlHint'] as String? ??
        'https://example.com/image.jpg';
    final cancelLabel = widget.strings['cancel'] as String? ?? 'Cancel';
    final saveLabel = widget.strings['save'] as String? ?? 'Set';
    final controller = TextEditingController(text: _image);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(saveLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _image = controller.text.trim());
    }
    controller.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      // Switch to Kurdish tab if validation fails there (it's the required one)
      _langController.animateTo(0);
      return;
    }

    if (_nameControllers[Language.ku]!.text.trim().isEmpty) {
      _langController.animateTo(0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kurdish name is required'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.strings['fillAllFields'] as String? ??
                'Please select a category',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_image.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final state = context.read<AppState>();
    final order = state.nextItemOrder(_categoryId!);

    try {
      final translations = <Language, ItemTranslation>{};
      for (final lang in Language.values) {
        final name = _nameControllers[lang]!.text.trim();
        final description = _descriptionControllers[lang]!.text.trim();
        final ingredients = _ingredientControllers[lang]!.text.trim();
        translations[lang] = ItemTranslation(
          name: name,
          description: description.isEmpty ? null : description,
          ingredients: ingredients.isEmpty ? null : ingredients,
        );
      }
      final item = MenuItem(
        id: DateTime.now().millisecondsSinceEpoch,
        categoryId: _categoryId!,
        price: _price,
        image: _image,
        emoji: _emoji.isNotEmpty ? _emoji : null,
        order: order,
        translations: translations,
      );

      // Optimistic Update
      await state.upsertItem(item);

      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();

      if (!ready) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.strings['offline'] as String? ?? 'Saved locally (Offline)',
            ),
          ),
        );
        state.setAdminView(AdminView.items);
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
          backgroundColor: Colors.green,
        ),
      );
      state.setAdminView(AdminView.items);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _StepInfo {
  final String step;
  final String label;

  const _StepInfo(this.step, this.label);
}
