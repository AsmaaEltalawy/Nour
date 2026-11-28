import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nour/models/visit.dart';
import 'package:nour/repositories/visit_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClientVisitsViewModel extends ChangeNotifier {
  ClientVisitsViewModel({
    required this.storageKey,
    required this.clientId,
    VisitRepository? visitRepository,
  }) : _visitRepository = visitRepository ?? VisitRepository() {
    loadVisits();
  }

  final String storageKey;
  final Object? clientId;
  final VisitRepository _visitRepository;
  final List<Visit> _visits = [];

  Visit? selectedVisit;
  bool isLoading = true;
  String? errorMessage;

  List<Visit> get visits => List.unmodifiable(_visits);

  String get _validClientId {
    final id = clientId?.toString().trim() ?? '';
    if (id.isEmpty) throw Exception('Client ID is missing.');
    return id;
  }

  Future<void> loadVisits() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      await _loadLocalVisits();
      isLoading = false;
      notifyListeners();

      final cloudVisits = await _visitRepository.getVisits(_validClientId);
      _visits
        ..clear()
        ..addAll(cloudVisits);
      selectedVisit = _visits.isEmpty ? null : _visits.first;
      await _saveLocalVisits(preferences);
    } catch (error, stackTrace) {
      debugPrint('Unable to load visits from Supabase: $error');
      debugPrintStack(stackTrace: stackTrace);
      errorMessage = 'Unable to load visits from Supabase.';
      if (preferences == null) {
        try {
          await _loadLocalVisits();
        } catch (localError) {
          debugPrint('Unable to load local visits: $localError');
          _visits.clear();
          selectedVisit = null;
        }
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addVisit(String type) async {
    final visit = Visit(
      clientId: _validClientId,
      date: DateTime.now(),
      type: type,
      notes: '',
    );
    await _insertCloudVisit(visit);
    _visits.insert(0, visit);
    selectedVisit = visit;
    await saveVisits();
    notifyListeners();
  }

  Future<void> updateSection(
    Visit visit,
    String key,
    Map<String, String> values,
  ) async {
    visit.sectionData[key] = values;
    if (key == 'notes') {
      visit.notes = values['Visit notes']?.trim() ?? '';
    }

    if (visit.id == null) {
      await _insertCloudVisit(visit);
    } else {
      await _visitRepository.updateVisit(visit, _validClientId);
    }

    await saveVisits();
    notifyListeners();
  }

  Future<void> deleteVisit(Visit visit) async {
    await _visitRepository.deleteVisit(visit, _validClientId);
    _visits.removeWhere((item) => identical(item, visit));
    if (identical(selectedVisit, visit)) {
      selectedVisit = _visits.isEmpty ? null : _visits.first;
    }
    await saveVisits();
    notifyListeners();
  }

  Future<void> saveVisits() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await _saveLocalVisits(preferences);
    } catch (error) {
      debugPrint('Unable to persist visits locally: $error');
    }
  }

  Future<void> _saveLocalVisits(SharedPreferences preferences) async {
    final saved = await preferences.setStringList(
      storageKey,
      _visits.map((visit) => jsonEncode(visit.toJson())).toList(),
    );
    if (!saved) {
      debugPrint('Unable to persist visits for $storageKey.');
    }
  }

  Future<void> _insertCloudVisit(Visit visit) async {
    await _visitRepository.createVisit(visit, _validClientId);
  }

  Future<void> _loadLocalVisits() async {
    final preferences = await SharedPreferences.getInstance();
    final localVisits = preferences.getStringList(storageKey) ?? [];
    _visits
      ..clear()
      ..addAll(
        localVisits.map((encoded) => Visit.fromJson(jsonDecode(encoded))),
      );
    selectedVisit = _visits.isEmpty ? null : _visits.first;
  }
}
