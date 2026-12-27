/// An id with the name to show for it.
typedef Ref = ({String id, String name});

Ref? refOf(Map<String, dynamic>? json) =>
    json == null ? null : (id: json['id'], name: json['name']);
