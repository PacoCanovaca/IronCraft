class ClientModel {
  const ClientModel({
    required this.id,
    required this.trainerId,
    required this.name,
    this.email,
    this.notes,
  });

  final String id;
  final String trainerId;
  final String name;
  final String? email;
  final String? notes;

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: json['id'] as String,
      trainerId: (json['trainer_id'] as String?) ?? '',
      name: json['name'] as String,
      email: json['email'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class ClientGroupModel {
  const ClientGroupModel({
    required this.id,
    required this.trainerId,
    required this.name,
    this.description,
    this.clients = const [],
  });

  final String id;
  final String trainerId;
  final String name;
  final String? description;
  final List<ClientModel> clients;

  factory ClientGroupModel.fromJson(Map<String, dynamic> json) {
    final rawClients = (json['clients'] as List<dynamic>?) ?? const [];
    return ClientGroupModel(
      id: json['id'] as String,
      trainerId: (json['trainer_id'] as String?) ?? '',
      name: json['name'] as String,
      description: json['description'] as String?,
      clients: rawClients
          .map((e) => ClientModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
