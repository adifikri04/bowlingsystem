class LaneModel {
  final String id;
  final String laneName;
  final String description;
  final String status; // 'active' or 'maintenance'

  LaneModel({
    required this.id,
    required this.laneName,
    required this.description,
    required this.status,
  });

  factory LaneModel.fromMap(Map<String, dynamic> data, String id) {
    return LaneModel(
      id: id,
      laneName: data['laneName'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'active',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'laneName': laneName,
      'description': description,
      'status': status,
    };
  }
}
