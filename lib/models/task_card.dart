/// "AS-FLD-26-03 · Flood, Dhemaji", from the "incident" of a board or a task.
String incidentTitleOf(Map<String, dynamic> incident) =>
    [?incident['code'], incident['name']].join(' · ');

/// A task on the board and in the War Room's district panel.
class TaskCard {
  final String id;
  final String code; // T-0001
  final String title;
  final String status;
  final String source;
  final int escalationCount;
  final DateTime dueAt;
  final DateTime? doneAt;
  final String? blockedReason;
  final String districtId;
  final String districtName;
  final String departmentId;
  final String departmentName;
  final String ownerId;
  final String ownerName;
  final String? ownerDesignation;
  final String? ownerDepartment;
  final String? ownerMobile; // masked by the server
  final int fileCount;

  TaskCard.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      code = json['code'],
      title = json['title'],
      status = json['status'],
      source = json['source'],
      escalationCount = json['escalationCount'],
      dueAt = DateTime.parse(json['dueAt']),
      doneAt = DateTime.tryParse(json['doneAt'] ?? ''),
      blockedReason = json['blockedReason'],
      districtId = json['district']['id'],
      districtName = json['district']['name'],
      departmentId = json['department']['id'],
      departmentName = json['department']['name'],
      ownerId = json['owner']['id'],
      ownerName = json['owner']['name'],
      ownerDesignation = json['owner']['designation'],
      ownerDepartment = json['owner']['department'],
      ownerMobile = json['owner']['mobile'],
      fileCount = json['fileCount'];
}
