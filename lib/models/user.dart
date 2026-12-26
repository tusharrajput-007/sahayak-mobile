class User {
  final String id;
  final String name;
  final String email;
  final String roleName;
  final String? designation;
  final List<String> permissions;

  /// The user set up an authenticator app, so its codes can be used.
  final bool hasAuthenticator;

  User.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['name'],
      email = json['email'],
      roleName = json['role']['name'],
      designation = json['designation']?['name'],
      permissions = List<String>.from(json['permissions']),
      hasAuthenticator = json['authenticatorSince'] != null;
}
