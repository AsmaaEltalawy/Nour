import 'package:muscle_map/muscle_map.dart';
import 'package:nour/models/client.dart';
import 'package:nour/models/visit.dart';

class BodyMeasurementViewModel {
  const BodyMeasurementViewModel({
    required this.isFemale,
    required this.chest,
    required this.waist,
    required this.hip,
    required this.height,
  });

  final bool isFemale;
  final String chest;
  final String waist;
  final String hip;
  final String height;

  factory BodyMeasurementViewModel.fromVisits({
    required Client client,
    required List<Visit> visits,
  }) {
    final latestVisit = visits.isEmpty
        ? null
        : visits.reduce((a, b) => a.date.isAfter(b.date) ? a : b);
    final visitData = latestVisit?.sectionData;
    final sex = (visitData?['plan']?['Sex'] ?? visitData?['data']?['Sex'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final sizeData =
        latestVisit?.sectionData['sizes'] ?? const <String, String>{};

    String measurement(String key, [String fallback = '']) {
      final value = sizeData[key]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    return BodyMeasurementViewModel(
      isFemale:
          sex.startsWith('f') || sex.contains('female') || sex.contains('أنثى'),
      chest: measurement('Chest (cm)'),
      waist: measurement('Waist (cm)'),
      hip: measurement('Hip (cm)'),
      height: measurement('Height (cm)', client.height),
    );
  }

  String get bodyMap => isFemale ? Maps.FEMALE_FRONT_BODY : Maps.FRONT_BODY;

  String get chestLabel => _formatMeasurement(chest);

  String get waistLabel => _formatMeasurement(waist);

  String get hipLabel => _formatMeasurement(hip);

  String get heightLabel => _formatMeasurement(height);

  String _formatMeasurement(String value) {
    final trimmedValue = value.trim();
    return trimmedValue.isEmpty ? '—' : '$trimmedValue cm';
  }
}
