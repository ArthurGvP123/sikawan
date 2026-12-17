class UserModel {
  final String uid;
  final String email;
  final String name;
  final String institution;
  final String? photoUrl; // Properti baru

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.institution,
    this.photoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'institution': institution,
      'photoUrl': photoUrl,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      institution: map['institution'] ?? '',
      photoUrl: map['photoUrl'],
    );
  }
}