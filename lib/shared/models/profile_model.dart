/// Perfil de usuario (`public.perfiles`), sin codegen (clase inmutable estándar).
class ProfileModel {
  const ProfileModel({
    this.id,
    this.name,
    this.branchName,
    this.role,
    this.email,
    this.organizationId,
    this.canChangeDate = false,
    this.protectSettings = false,
    this.protectDashboard = false,
  });

  final String? id;
  final String? name;
  final String? branchName;
  final String? role;
  final String? email;
  final String? organizationId;

  /// Permiso individual del vendedor para cambiar la fecha de una venta.
  final bool canChangeDate;

  /// Si está activo, el hub Configuración y sus subrutas piden contraseña.
  final bool protectSettings;

  /// Si está activo, el Dashboard inicia en Modo Mostrador hasta desbloquear.
  final bool protectDashboard;

  factory ProfileModel.fromJson(Map<String, Object?> json) {
    return ProfileModel(
      id: json['id'] as String?,
      name: json['nombre'] as String?,
      branchName: json['sucursal'] as String?,
      role: json['rol'] as String?,
      email: json['email'] as String?,
      organizationId: json['organizacion_id'] as String?,
      canChangeDate: json['puede_cambiar_fecha'] as bool? ?? false,
      protectSettings: json['proteger_configuracion'] as bool? ?? false,
      protectDashboard: json['proteger_dashboard'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'nombre': name,
    'sucursal': branchName,
    'rol': role,
    'email': email,
    'organizacion_id': organizationId,
    'puede_cambiar_fecha': canChangeDate,
    'proteger_configuracion': protectSettings,
    'proteger_dashboard': protectDashboard,
  };

  ProfileModel copyWith({
    String? id,
    String? name,
    String? branchName,
    String? role,
    String? email,
    String? organizationId,
    bool? canChangeDate,
    bool? protectSettings,
    bool? protectDashboard,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      branchName: branchName ?? this.branchName,
      role: role ?? this.role,
      email: email ?? this.email,
      organizationId: organizationId ?? this.organizationId,
      canChangeDate: canChangeDate ?? this.canChangeDate,
      protectSettings: protectSettings ?? this.protectSettings,
      protectDashboard: protectDashboard ?? this.protectDashboard,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ProfileModel &&
            other.id == id &&
            other.name == name &&
            other.branchName == branchName &&
            other.role == role &&
            other.email == email &&
            other.organizationId == organizationId &&
            other.canChangeDate == canChangeDate &&
            other.protectSettings == protectSettings &&
            other.protectDashboard == protectDashboard);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    branchName,
    role,
    email,
    organizationId,
    canChangeDate,
    protectSettings,
    protectDashboard,
  );
}
