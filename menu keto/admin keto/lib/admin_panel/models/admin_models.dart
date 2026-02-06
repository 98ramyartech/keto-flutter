/// Permissions available in the admin panel.
class AdminPermissions {
  final bool manageMenu;
  final bool manageProfiles;
  final bool manageRoles;
  final bool manageOrders;
  final bool manageSettings;
  final bool manageMedia;

  const AdminPermissions({
    this.manageMenu = false,
    this.manageProfiles = false,
    this.manageRoles = false,
    this.manageOrders = false,
    this.manageSettings = false,
    this.manageMedia = false,
  });

  const AdminPermissions.full()
      : manageMenu = true,
        manageProfiles = true,
        manageRoles = true,
        manageOrders = true,
        manageSettings = true,
        manageMedia = true;

  AdminPermissions copyWith({
    bool? manageMenu,
    bool? manageProfiles,
    bool? manageRoles,
    bool? manageOrders,
    bool? manageSettings,
    bool? manageMedia,
  }) {
    return AdminPermissions(
      manageMenu: manageMenu ?? this.manageMenu,
      manageProfiles: manageProfiles ?? this.manageProfiles,
      manageRoles: manageRoles ?? this.manageRoles,
      manageOrders: manageOrders ?? this.manageOrders,
      manageSettings: manageSettings ?? this.manageSettings,
      manageMedia: manageMedia ?? this.manageMedia,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'manageMenu': manageMenu,
      'manageProfiles': manageProfiles,
      'manageRoles': manageRoles,
      'manageOrders': manageOrders,
      'manageSettings': manageSettings,
      'manageMedia': manageMedia,
    };
  }

  factory AdminPermissions.fromMap(Map<String, dynamic> map) {
    return AdminPermissions(
      manageMenu: map['manageMenu'] as bool? ?? false,
      manageProfiles: map['manageProfiles'] as bool? ?? false,
      manageRoles: map['manageRoles'] as bool? ?? false,
      manageOrders: map['manageOrders'] as bool? ?? false,
      manageSettings: map['manageSettings'] as bool? ?? false,
      manageMedia: map['manageMedia'] as bool? ?? false,
    );
  }
}

/// Extended Role model with admin permissions.
class AdminRoleConfig {
  final String roleId;
  final AdminPermissions permissions;

  const AdminRoleConfig({
    required this.roleId,
    required this.permissions,
  });

  Map<String, dynamic> toMap() => {
        'roleId': roleId,
        'permissions': permissions.toMap(),
      };

  factory AdminRoleConfig.fromMap(Map<String, dynamic> map) {
    return AdminRoleConfig(
      roleId: map['roleId'] as String,
      permissions:
          AdminPermissions.fromMap(Map<String, dynamic>.from(map['permissions'] as Map? ?? {})),
    );
  }
}

/// Simple admin config used for app-wide settings like admin password, defaults, etc.
class AdminConfig {
  final String? passwordHash;
  final String? passwordSalt;

  const AdminConfig({
    this.passwordHash,
    this.passwordSalt,
  });

  AdminConfig copyWith({
    String? passwordHash,
    String? passwordSalt,
  }) {
    return AdminConfig(
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
    );
  }

  Map<String, dynamic> toMap() => {
        'passwordHash': passwordHash,
        'passwordSalt': passwordSalt,
      };

  factory AdminConfig.fromMap(Map<String, dynamic> map) {
    return AdminConfig(
      passwordHash: map['passwordHash'] as String?,
      passwordSalt: map['passwordSalt'] as String?,
    );
  }
}

/// Simple audit log entry for admin changes.
class ChangeLogEntry {
  final String id;
  final String entityType;
  final String entityId;
  final String action; // create, update, delete
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final String? userId;
  final int createdAt;

  const ChangeLogEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    required this.createdAt,
    this.before,
    this.after,
    this.userId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'entityType': entityType,
        'entityId': entityId,
        'action': action,
        'before': before,
        'after': after,
        'userId': userId,
        'createdAt': createdAt,
      };

  factory ChangeLogEntry.fromMap(Map<String, dynamic> map) {
    return ChangeLogEntry(
      id: map['id'] as String? ?? '',
      entityType: map['entityType'] as String? ?? '',
      entityId: map['entityId'] as String? ?? '',
      action: map['action'] as String? ?? '',
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      before: map['before'] is Map
          ? Map<String, dynamic>.from(map['before'] as Map)
          : null,
      after: map['after'] is Map
          ? Map<String, dynamic>.from(map['after'] as Map)
          : null,
      userId: map['userId'] as String?,
    );
  }
}


