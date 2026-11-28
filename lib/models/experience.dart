import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Represents one experience returned by the Django portfolio API.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.organization,
    required this.description,
    required this.responsibilities,
    required this.category,
    this.thumbnail,
    required this.startedOn,
    this.endedOn,
    this.categoryLabel = '',
    this.isOngoing = false,
    this.createdAt,
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = '',
  });

  @JsonKey(includeToJson: false)
  final String? id;

  final String title;
  final String organization;
  final String description;
  final List<String> responsibilities;
  final String category;
  final String? thumbnail;
  final String startedOn;
  final String? endedOn;

  @JsonKey(includeToJson: false)
  final String categoryLabel;

  @JsonKey(includeToJson: false)
  final bool isOngoing;

  @JsonKey(includeToJson: false)
  final String? createdAt;

  @JsonKey(includeToJson: false)
  final int starCount;

  @JsonKey(includeToJson: false)
  final bool isStarred;

  @JsonKey(includeToJson: false)
  final String starredByNames;

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
