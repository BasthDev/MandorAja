enum UserRole { client, mandor, admin }

enum ProjectStatus {
  pendingSurvey('pending_survey', 'Menunggu Survei'),
  negotiating('negotiating', 'Negosiasi RAB'),
  awaitingDp('awaiting_dp', 'Menunggu DP'),
  inProgress('in_progress', 'Sedang Berjalan'),
  completed('completed', 'Selesai'),
  cancelled('cancelled', 'Dibatalkan');

  const ProjectStatus(this.value, this.label);
  final String value;
  final String label;

  static ProjectStatus fromString(String value) {
    return ProjectStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ProjectStatus.pendingSurvey,
    );
  }
}

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.clientId,
    required this.title,
    required this.category,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.createdAt,
    this.photoPaths = const [],
    this.surveyorId,
    this.mandorId,
    this.warrantyEndDate,
  });

  final String id;
  final String clientId;
  final String? surveyorId;
  final String? mandorId;
  final String title;
  final String category;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final ProjectStatus status;
  final DateTime createdAt;
  final List<String> photoPaths;
  final DateTime? warrantyEndDate;

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id'] as String,
      clientId: json['client_id'] as String,
      surveyorId: json['surveyor_id'] as String?,
      mandorId: json['mandor_id'] as String?,
      title: json['title'] as String,
      category: json['category'] as String,
      description: json['description'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      status: ProjectStatus.fromString(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      photoPaths: (json['photo_paths'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      warrantyEndDate: json['warranty_end_date'] != null
          ? DateTime.parse(json['warranty_end_date'] as String)
          : null,
    );
  }
}
