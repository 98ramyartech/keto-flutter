import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/firebase_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/responsive.dart';
import '../utils/slugify.dart';
import '../widgets/app_image.dart';
import '../widgets/media_picker_sheet.dart';

class AdminProfilesScreen extends StatefulWidget {
  final Map<String, dynamic> strings;
  const AdminProfilesScreen({super.key, required this.strings});

  @override
  State<AdminProfilesScreen> createState() => _AdminProfilesScreenState();
}

class _AdminProfilesScreenState extends State<AdminProfilesScreen> {
  static const int _pageSize = 20;
  bool _busy = false;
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
    final profiles = state.profiles;
    final roles = [...state.roles]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    _syncVisibleCount(profiles.length);
    final visibleProfiles = profiles.take(_visibleCount).toList();
    final showLoader = _isLoadingMore && visibleProfiles.isNotEmpty;
    final lang = state.language;
    final gap = context.rSize(12);
    final isCompact = context.isNarrow;
    final isCompactCard = MediaQuery.sizeOf(context).width < 560;

    final editLabel = widget.strings['edit'] as String? ?? 'Edit';
    final deleteLabel = widget.strings['delete'] as String? ?? 'Delete';
    final activeLabel = widget.strings['active'] as String? ?? 'Active';
    final inactiveLabel = widget.strings['hidden'] as String? ?? 'Inactive';
    final addProfileLabel =
        widget.strings['newProfile'] as String? ?? 'New Profile';
    const manageRolesLabel = 'Manage roles';

    final perms = () {
      final profile = state.currentAdminProfile;
      if (profile == null) return null;
      final cfg = state.roleConfigs[profile.role];
      return cfg?.permissions;
    }();
    final canManageProfiles = perms?.manageProfiles ?? true;
    final canManageRoles = perms?.manageRoles ?? true;

    final roleButton = OutlinedButton.icon(
      onPressed: _busy || !canManageRoles ? null : () => _openRoleManager(state),
      icon: const Icon(Icons.workspace_premium_outlined),
      label: const Text(manageRolesLabel),
    );
    final addButton = FilledButton.icon(
      onPressed:
          _busy || !canManageProfiles ? null : () => _openProfileEditor(state, null),
      icon: const Icon(Icons.add),
      label: Text(addProfileLabel),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isCompact) ...[
          Text(
            widget.strings['team'] as String? ?? 'Profiles',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: KetoTheme.primary,
                ),
          ),
          SizedBox(height: context.rSize(4)),
          Text(
            'Admins & team members - ${profiles.length} total',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
          ),
          SizedBox(height: gap),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [roleButton, addButton],
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.strings['team'] as String? ?? 'Profiles',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: KetoTheme.primary,
                          ),
                    ),
                    SizedBox(height: context.rSize(4)),
                    Text(
                      'Admins & team members - ${profiles.length} total',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                  ],
                ),
              ),
              roleButton,
              SizedBox(width: gap),
              addButton,
            ],
          ),
        SizedBox(height: context.rSize(4)),
        Expanded(
          child: profiles.isEmpty
              ? Center(
                  child: Text(
                    'No profiles found',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: state.refreshRemote,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.only(bottom: context.rSize(32)),
                    itemCount: visibleProfiles.length + (showLoader ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (showLoader && index == visibleProfiles.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: context.rSize(12),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      final profile = visibleProfiles[index];
                      final role = roles.firstWhere(
                        (r) => r.id == profile.role,
                        orElse: () => roles.isNotEmpty
                            ? roles.first
                            : Role(id: 'na', name: 'Role', translations: {}),
                      );
                      final profileIndex = profiles.indexWhere(
                        (p) => p.id == profile.id,
                      );
                      final canMoveUp = profileIndex > 0;
                      final canMoveDown =
                          profileIndex != -1 &&
                          profileIndex < profiles.length - 1;
                      final avatarRadius = context.rSize(
                        isCompactCard ? 24 : 30,
                      );
                      final avatar = CircleAvatar(
                        radius: avatarRadius,
                        backgroundColor:
                            KetoTheme.accent.withValues(alpha: 0.12),
                        backgroundImage: profile.image.isNotEmpty
                            ? appImageProvider(profile.image)
                            : null,
                        child: profile.image.isEmpty
                            ? Text(
                                profile.displayName(lang).characters.first,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: KetoTheme.primary,
                                ),
                              )
                            : null,
                      );
                      final infoColumn = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: context.rSize(8),
                            runSpacing: context.rSize(6),
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                profile.displayName(lang),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.rSize(10),
                                  vertical: context.rSize(6),
                                ),
                                decoration: BoxDecoration(
                                  color: KetoTheme.adminShell,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: KetoTheme.adminBorder,
                                  ),
                                ),
                                child: Text(
                                  role.label(lang),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: context.rSize(8),
                                  vertical: context.rSize(4),
                                ),
                                decoration: BoxDecoration(
                                  color: profile.isActive
                                      ? Colors.green.withValues(alpha: 0.12)
                                      : Colors.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  profile.isActive
                                      ? activeLabel
                                      : inactiveLabel,
                                  style: TextStyle(
                                    color: profile.isActive
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.rSize(4)),
                          if (profile.bio(lang)?.isNotEmpty ?? false)
                            Text(
                              profile.bio(lang)!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                          if (profile.email != null &&
                              profile.email!.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(
                                top: context.rSize(6),
                              ),
                              child: Text(
                                profile.email!,
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ),
                        ],
                      );
                      final editButton = IconButton(
                        tooltip: editLabel,
                        icon: const Icon(Icons.edit),
                        onPressed: _busy || !canManageProfiles
                            ? null
                            : () => _openProfileEditor(state, profile),
                      );
                      final moveUpButton = IconButton(
                        tooltip: 'Move up',
                        icon: const Icon(Icons.keyboard_arrow_up),
                        onPressed:
                            _busy || !canManageProfiles || !canMoveUp
                                ? null
                                : () => state.moveProfile(profile.id, -1),
                      );
                      final moveDownButton = IconButton(
                        tooltip: 'Move down',
                        icon: const Icon(Icons.keyboard_arrow_down),
                        onPressed:
                            _busy || !canManageProfiles || !canMoveDown
                                ? null
                                : () => state.moveProfile(profile.id, 1),
                      );
                      final deleteButton = IconButton(
                        tooltip: deleteLabel,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: _busy || !canManageProfiles
                            ? null
                            : () => _confirmDeleteProfile(state, profile),
                      );
                      final activeSwitch = Switch(
                        value: profile.isActive,
                        thumbColor:
                            WidgetStateProperty.all(KetoTheme.primary),
                        onChanged: _busy || !canManageProfiles
                            ? null
                            : (value) => _toggleActive(state, profile, value),
                      );
                      return Card(
                        margin: EdgeInsets.only(bottom: context.rSize(12)),
                        color: KetoTheme.adminSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: KetoTheme.adminBorder),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(context.rSize(14)),
                          child: isCompactCard
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        avatar,
                                        SizedBox(width: context.rSize(8)),
                                        Expanded(child: infoColumn),
                                      ],
                                    ),
                                    SizedBox(height: context.rSize(8)),
                                    Row(
                                      children: [
                                        moveUpButton,
                                        moveDownButton,
                                        editButton,
                                        deleteButton,
                                        const Spacer(),
                                        activeSwitch,
                                      ],
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    avatar,
                                    SizedBox(width: context.rSize(4)),
                                    Expanded(child: infoColumn),
                                    Column(
                                      children: [
                                        moveUpButton,
                                        moveDownButton,
                                        editButton,
                                        deleteButton,
                                        activeSwitch,
                                      ],
                                    ),
                                  ],
                                ),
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
    final totalCount = context.read<AppState>().profiles.length;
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

  Future<void> _toggleActive(
    AppState state,
    Profile profile,
    bool active,
  ) async {
    final updated = profile.copyWith(isActive: active);
    await _saveProfile(state, updated, isEdit: true);
  }

  Future<void> _openProfileEditor(AppState state, Profile? profile) async {
    if (state.roles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a role first.')),
      );
      return;
    }
    final result = await showModalBottomSheet<Profile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _ProfileEditorSheet(
          state: state,
          strings: widget.strings,
          profile: profile,
        ),
      ),
    );
    if (result != null) {
      await _saveProfile(state, result, isEdit: profile != null);
    }
  }

  Future<void> _saveProfile(
    AppState state,
    Profile profile, {
    required bool isEdit,
  }) async {
    setState(() => _busy = true);
      try {
        if (isEdit) {
          await state.updateProfile(profile);
        } else {
          await state.addProfile(profile);
        }
        final svc = FirebaseService.instance;
        final ready = await svc.ensureReady();
          if (!ready) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.strings['offline'] as String? ?? 'You are offline',
                  ),
                ),
              );
            }
            return;
        }
        if (isEdit) {
          await svc.updateProfile(profile.id, profile.toMap());
        } else {
          await svc.addProfile(profile);
        }
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isEdit ? 'Profile updated' : 'Profile added',
            ),
          ),
        );
      }
      } catch (e) {
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeleteProfile(AppState state, Profile profile) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.strings['delete'] as String? ?? 'Delete'),
        content: Text(
          '${widget.strings['deleteConfirm'] as String? ?? 'Are you sure?'} ${profile.displayName(state.language)}',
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
      if (confirm != true) return;
      setState(() => _busy = true);
      await state.removeProfile(profile.id);
      final svc = FirebaseService.instance;
      try {
        final ready = await svc.ensureReady();
        if (!ready) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.strings['offline'] as String? ?? 'You are offline',
                  ),
                ),
              );
            }
          return;
        }
        await svc.deleteProfile(profile.id);
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile deleted')),
          );
        }
      } catch (e) {
        await state.refreshRemote();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRoleManager(AppState state) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _RoleManagerDialog(
        state: state,
        onBusy: (value) => setState(() => _busy = value),
      ),
    );
  }
}

class _ProfileEditorSheet extends StatefulWidget {
  final AppState state;
  final Map<String, dynamic> strings;
  final Profile? profile;

  const _ProfileEditorSheet({
    required this.state,
    required this.strings,
    this.profile,
  });

  @override
  State<_ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<_ProfileEditorSheet>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late String _roleId;
  late bool _isActive;
  late String _image;
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final Map<Language, TextEditingController> _nameControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  final Map<Language, TextEditingController> _bioControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _roleId = profile?.role ?? widget.state.roles.first.id;
    _isActive = profile?.isActive ?? true;
    _image = profile?.image ?? '';
    _phoneController.text = profile?.phone ?? '';
    _emailController.text = profile?.email ?? '';
    for (final lang in Language.values) {
      _nameControllers[lang]!.text =
          profile?.translations[lang] ?? profile?.name ?? '';
      _bioControllers[lang]!.text = profile?.descriptions[lang] ?? '';
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    for (final c in _nameControllers.values) {
      c.dispose();
    }
    for (final c in _bioControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = context.isNarrow;
    final roles = [...widget.state.roles]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final title = widget.profile == null
        ? (widget.strings['newProfile'] as String? ?? 'New Profile')
        : '${widget.strings['edit'] as String? ?? 'Edit'} Profile';
    final chooseImage =
        widget.strings['chooseImage'] as String? ?? 'Choose image';
    final activeLabel = widget.strings['active'] as String? ?? 'Active';
    final imagePicker = GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: context.rSize(120),
        height: context.rSize(120),
        decoration: BoxDecoration(
          color: KetoTheme.adminShell,
          borderRadius: BorderRadius.circular(
            context.rSize(16),
          ),
          border: Border.all(color: KetoTheme.adminBorder),
        ),
        child: _image.isEmpty
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_outlined),
                  SizedBox(height: context.rSize(4)),
                  Text(chooseImage),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(
                  context.rSize(16),
                ),
                child: AppImage(
                  source: _image,
                  fit: BoxFit.cover,
                  placeholder: Container(color: KetoTheme.adminShell),
                  errorWidget: Container(color: KetoTheme.adminShell),
                ),
              ),
      ),
    );
    final contactFields = isCompact
        ? Column(
            children: [
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                ),
              ),
              SizedBox(height: context.rSize(4)),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                ),
              ),
            ],
          )
        : Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                  ),
                ),
              ),
              SizedBox(width: context.rSize(4)),
              Expanded(
                child: TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email (optional)',
                  ),
                ),
              ),
            ],
          );
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          context.rSize(16),
          context.rSize(16),
          context.rSize(16),
          context.rSize(24),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: KetoTheme.primary,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              SizedBox(height: context.rSize(4)),
              if (isCompact)
                Column(
                  children: [
                    imagePicker,
                    SizedBox(height: context.rSize(4)),
                    DropdownButtonFormField<String>(
                      initialValue: _roleId,
                      decoration: const InputDecoration(
                        labelText: 'Role',
                      ),
                      items: roles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text(r.label(widget.state.language)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _roleId = value);
                      },
                    ),
                    SizedBox(height: context.rSize(4)),
                    contactFields,
                    SizedBox(height: context.rSize(4)),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(activeLabel),
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    imagePicker,
                    SizedBox(width: context.rSize(4)),
                    Expanded(
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: _roleId,
                            decoration: const InputDecoration(
                              labelText: 'Role',
                            ),
                            items: roles
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r.id,
                                    child: Text(r.label(widget.state.language)),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _roleId = value);
                              }
                            },
                          ),
                          SizedBox(height: context.rSize(4)),
                          contactFields,
                          SizedBox(height: context.rSize(4)),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(activeLabel),
                            value: _isActive,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              SizedBox(height: context.rSize(4)),
              DefaultTabController(
                length: Language.values.length,
                child: Column(
                  children: [
                    TabBar(
                      isScrollable: true,
                      indicatorColor: KetoTheme.primary,
                      labelColor: KetoTheme.primary,
                      tabs: Language.values
                          .map((lang) => Tab(text: lang.code.toUpperCase()))
                          .toList(),
                    ),
                    SizedBox(height: context.rSize(4)),
                    SizedBox(
                      height: Responsive.dialogHeight(context, 220),
                      child: TabBarView(
                        children: Language.values.map((lang) {
                          return SingleChildScrollView(
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _nameControllers[lang],
                                  decoration: const InputDecoration(
                                    labelText: 'Name',
                                  ),
                                ),
                                SizedBox(height: context.rSize(4)),
                                TextFormField(
                                  controller: _bioControllers[lang],
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    labelText:
                                        widget.strings['descriptionLabel']
                                                as String? ??
                                            'Bio',
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.rSize(4)),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        widget.strings['cancel'] as String? ?? 'Cancel',
                      ),
                    ),
                  ),
                  SizedBox(width: context.rSize(4)),
                  Expanded(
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
      ),
    );
  }

  Future<void> _pickImage() async {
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
    final fallbackLabel =
        widget.state.strings['newProfile'] as String? ?? 'New Profile';
    var baseName = '';
    for (final lang in [
      Language.ku,
      Language.en,
      Language.ar,
      Language.fa,
    ]) {
      final value = _nameControllers[lang]!.text.trim();
      if (value.isNotEmpty) {
        baseName = value;
        break;
      }
    }
    if (baseName.isEmpty) baseName = fallbackLabel;

    final id = widget.profile?.id ?? slugify(baseName, prefix: 'profile');
    final translations = <Language, String>{};
    final bios = <Language, String?>{};
    for (final lang in Language.values) {
      final name = _nameControllers[lang]!.text.trim();
      if (name.isNotEmpty) translations[lang] = name;
      final bio = _bioControllers[lang]!.text.trim();
      if (bio.isNotEmpty) bios[lang] = bio;
    }
    if (translations.isEmpty) {
      translations[widget.state.language] = fallbackLabel;
    }
    final profile = Profile(
      id: id,
      role: _roleId,
      name: baseName,
      translations: translations,
      descriptions: bios,
      image: _image,
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      socials: widget.profile?.socials ?? {},
      isActive: _isActive,
      order: widget.profile?.order ?? widget.state.nextProfileOrder(),
    );
    Navigator.pop(context, profile);
  }
}

class _RoleManagerDialog extends StatefulWidget {
  final AppState state;
  final ValueChanged<bool> onBusy;

  const _RoleManagerDialog({required this.state, required this.onBusy});

  @override
  State<_RoleManagerDialog> createState() => _RoleManagerDialogState();
}

class _RoleManagerDialogState extends State<_RoleManagerDialog> {
  final Map<Language, TextEditingController> _nameControllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };
  bool _submitting = false;

  @override
  void dispose() {
    for (final c in _nameControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final strings = widget.state.strings;
    final roles = [...widget.state.roles]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final dialogWidth = Responsive.dialogWidth(context, 460);
    final dialogHeight = Responsive.dialogHeight(context, 420);
    return AlertDialog(
      title: const Text('Manage roles'),
      content: SizedBox(
        width: dialogWidth,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: dialogHeight),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'Current roles',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                SizedBox(height: context.rSize(4)),
            ...roles.map((role) {
              final roleIndex = roles.indexWhere((r) => r.id == role.id);
              final canMoveUp = roleIndex > 0;
              final canMoveDown =
                  roleIndex != -1 && roleIndex < roles.length - 1;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(role.label(lang)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_up),
                      onPressed: _submitting || !canMoveUp
                          ? null
                          : () async {
                              await widget.state.moveRole(role.id, -1);
                              if (mounted) setState(() {});
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down),
                      onPressed: _submitting || !canMoveDown
                          ? null
                          : () async {
                              await widget.state.moveRole(role.id, 1);
                              if (mounted) setState(() {});
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: _submitting ? null : () => _editRole(role),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      onPressed: _submitting ? null : () => _removeRole(role),
                    ),
                  ],
                ),
              );
            }),
                const Divider(),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'Add role',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                SizedBox(height: context.rSize(4)),
                DefaultTabController(
                  length: Language.values.length,
                  child: Column(
                    children: [
                      TabBar(
                        isScrollable: true,
                        indicatorColor: KetoTheme.primary,
                        labelColor: KetoTheme.primary,
                        tabs: Language.values
                            .map((l) => Tab(text: l.code.toUpperCase()))
                            .toList(),
                      ),
                      SizedBox(height: context.rSize(4)),
                      SizedBox(
                        height: Responsive.dialogHeight(context, 160),
                        child: TabBarView(
                          children: Language.values.map((l) {
                            return Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rSize(4),
                              ),
                              child: TextField(
                                controller: _nameControllers[l],
                                decoration: const InputDecoration(
                                  labelText: 'Role name',
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: Text(strings['cancel'] as String? ?? 'Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _saveRole,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add role'),
        ),
      ],
    );
  }

  Future<void> _saveRole() async {
    final baseName = _nameControllers[Language.ku]!.text.trim().isNotEmpty
        ? _nameControllers[Language.ku]!.text.trim()
        : _nameControllers[Language.en]!.text.trim();
    if (baseName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Role name is required')),
      );
      return;
    }
    final translations = <Language, String>{};
    for (final entry in _nameControllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        translations[entry.key] = entry.value.text.trim();
      }
    }
    final role = Role(
      id: slugify(baseName, prefix: 'role'),
      name: baseName,
      translations: translations,
      order: widget.state.nextRoleOrder(),
    );
    setState(() => _submitting = true);
    widget.onBusy(true);
    try {
      await widget.state.addRole(role);
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.state.strings['offline'] as String? ??
                    'You are offline',
              ),
            ),
          );
        }
        return;
      }
      await svc.addRole(role);
      await widget.state.refreshRemote();
      for (final c in _nameControllers.values) {
        c.clear();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role added')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
      widget.onBusy(false);
    }
  }

  Future<void> _editRole(Role role) async {
    final updated = await showDialog<Role>(
      context: context,
      builder: (context) => _RoleEditorDialog(
        role: role,
        state: widget.state,
      ),
    );
    if (updated == null) return;
    setState(() => _submitting = true);
    widget.onBusy(true);
    try {
      await widget.state.updateRole(updated);
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.state.strings['offline'] as String? ??
                    'You are offline',
              ),
            ),
          );
        }
        return;
      }
      await svc.updateRole(updated.id, updated.toMap());
      await widget.state.refreshRemote();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
      widget.onBusy(false);
    }
  }

  Future<void> _removeRole(Role role) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete role'),
        content: Text(
          'Delete role ${role.label(widget.state.language)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.state.strings['cancel'] as String? ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(widget.state.strings['delete'] as String? ?? 'Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _submitting = true);
    widget.onBusy(true);
    try {
      await widget.state.removeRole(role.id);
      final svc = FirebaseService.instance;
      final ready = await svc.ensureReady();
      if (!ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.state.strings['offline'] as String? ??
                    'You are offline',
              ),
            ),
          );
        }
        return;
      }
      await svc.deleteRole(role.id);
      await widget.state.refreshRemote();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role deleted')),
        );
      }
    } catch (e) {
      await widget.state.refreshRemote();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
      widget.onBusy(false);
    }
  }
}

class _RoleEditorDialog extends StatefulWidget {
  final Role role;
  final AppState state;

  const _RoleEditorDialog({required this.role, required this.state});

  @override
  State<_RoleEditorDialog> createState() => _RoleEditorDialogState();
}

class _RoleEditorDialogState extends State<_RoleEditorDialog> {
  final Map<Language, TextEditingController> _controllers = {
    for (final lang in Language.values) lang: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    for (final lang in Language.values) {
      _controllers[lang]!.text =
          widget.role.translations[lang] ?? widget.role.name;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.state.strings;
    final dialogWidth = Responsive.dialogWidth(context, 460);
    final dialogHeight = Responsive.dialogHeight(context, 220);
    return AlertDialog(
      title: const Text('Edit role'),
      content: SizedBox(
        width: dialogWidth,
        child: DefaultTabController(
          length: Language.values.length,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                isScrollable: true,
                indicatorColor: KetoTheme.primary,
                labelColor: KetoTheme.primary,
                tabs: Language.values
                    .map((l) => Tab(text: l.code.toUpperCase()))
                    .toList(),
              ),
              SizedBox(height: context.rSize(8)),
              SizedBox(
                height: dialogHeight,
                child: TabBarView(
                  children: Language.values.map((l) {
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rSize(4),
                      ),
                      child: TextField(
                        controller: _controllers[l],
                        decoration: const InputDecoration(
                          labelText: 'Role name',
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings['cancel'] as String? ?? 'Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(strings['save'] as String? ?? 'Save'),
        ),
      ],
    );
  }

  void _save() {
    final baseName = _controllers[Language.ku]!.text.trim().isNotEmpty
        ? _controllers[Language.ku]!.text.trim()
        : _controllers[Language.en]!.text.trim();
    if (baseName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Role name is required')),
      );
      return;
    }
    final translations = <Language, String>{};
    for (final entry in _controllers.entries) {
      if (entry.value.text.trim().isNotEmpty) {
        translations[entry.key] = entry.value.text.trim();
      }
    }
    final updated = widget.role.copyWith(
      name: baseName,
      translations: translations,
    );
    Navigator.pop(context, updated);
  }
}
