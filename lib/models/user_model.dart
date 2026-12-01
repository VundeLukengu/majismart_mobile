class UserModel {
  final int id;
  final String nom;
  final String email;
  final String role;
  final String? adresse;
  final String? telephone;
  final String? meterId;

  UserModel({
    required this.id,
    required this.nom,
    required this.email,
    required this.role,
    this.adresse,
    this.telephone,
    this.meterId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nom: json['nom']?.toString() ?? json['name']?.toString() ?? 'Utilisateur Client',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'client',
      adresse: json['adresse']?.toString() ?? json['address']?.toString(),
      telephone: json['telephone']?.toString() ?? json['phone']?.toString(),
      meterId: json['meter_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'email': email,
      'role': role,
      'adresse': adresse,
      'telephone': telephone,
      'meter_id': meterId,
    };
  }

  UserModel copyWith({
    String? nom,
    String? email,
    String? adresse,
    String? telephone,
  }) {
    return UserModel(
      id: id,
      nom: nom ?? this.nom,
      email: email ?? this.email,
      role: role,
      adresse: adresse ?? this.adresse,
      telephone: telephone ?? this.telephone,
      meterId: meterId,
    );
  }
}
