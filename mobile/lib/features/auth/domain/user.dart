class AppUser {
  final int id;
  final String name;
  final String email;
  final String role;
  final bool mustChangePin;
  final String? businessName;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.mustChangePin,
    this.businessName,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as int,
    name: j['name'] as String,
    email: j['email'] as String,
    role: j['role'] as String,
    mustChangePin: j['must_change_pin'] as bool,
    businessName: (j['business'] as Map<String, dynamic>?)?['name'] as String?,
  );
}
