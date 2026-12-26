import 'package:sahayak_mobile/models/incident.dart';

/// What the header and the menu show on every page (GET /console/frame).
class ConsoleFrame {
  /// Open operation centers, newest first.
  final List<Incident> incidents;
  final int tasksOverdue;
  final int meetingsLive;
  final bool whatsappEnabled;

  /// Outside services with problems; empty when all is well.
  final List<NetworkProblem> network;

  ConsoleFrame.fromJson(Map<String, dynamic> json)
    : incidents = [
        for (final item in json['incidents']) Incident.fromJson(item),
      ],
      tasksOverdue = json['badges']['tasksOverdue'],
      meetingsLive = json['badges']['meetingsLive'],
      whatsappEnabled = json['features']['whatsapp'],
      network = [
        for (final item in json['network'] ?? []) NetworkProblem.fromJson(item),
      ];
}

class NetworkProblem {
  final String name;
  final bool isDown; // otherwise only degraded

  NetworkProblem.fromJson(Map<String, dynamic> json)
    : name = json['name'],
      isDown = json['status'] == 'DOWN';
}
