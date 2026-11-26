import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_model.freezed.dart';
part 'profile_model.g.dart';

@freezed
@JsonSerializable()
class ProfileModel with _$ProfileModel {
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: true)
  final String? id;

  @JsonKey(name: 'nombre', includeFromJson: true, includeToJson: true)
  final String? name;

  @JsonKey(name: 'sucursal', includeFromJson: true, includeToJson: true)
  final String? branchName;

  @JsonKey(name: 'rol', includeFromJson: true, includeToJson: true)
  final String? role;

  @JsonKey(name: 'email', includeFromJson: true, includeToJson: true)
  final String? email;

  /// Permiso individual del vendedor para cambiar la fecha de una venta.
  @JsonKey(name: 'puede_cambiar_fecha', defaultValue: false)
  final bool canChangeDate;

  ProfileModel({
    this.id,
    this.name,
    this.branchName,
    this.role,
    this.email,
    this.canChangeDate = false,
  });

  factory ProfileModel.fromJson(Map<String, Object?> json) =>
      _$ProfileModelFromJson(json);

  Map<String, dynamic> toJson() => _$ProfileModelToJson(this);
}
