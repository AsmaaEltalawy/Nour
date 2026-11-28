import 'dart:typed_data';

import 'package:nour/models/visit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VisitRepository {
  VisitRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Visit>> getVisits(Object clientId) async {
    final validClientId = clientId.toString().trim();
    if (validClientId.isEmpty) {
      throw Exception('Client ID is missing.');
    }
    final rows = await _client
        .from('visits')
        .select()
        .eq('client_id', validClientId)
        .order('visit_date', ascending: false);
    return rows.map((row) => Visit.fromMap(row)).toList();
  }

  Future<String> createVisit(Visit visit, Object clientId) async {
    visit.clientId = clientId.toString();
    final row = await _client
        .from('visits')
        .insert(visit.toMap())
        .select()
        .single();
    final id = '${row['id']}';
    visit.id = id;
    return id;
  }

  Future<void> updateVisit(Visit visit, Object clientId) {
    final validClientId = clientId.toString();
    if (visit.id == null) {
      throw Exception('Cannot update a visit without a valid ID.');
    }
    return _client
        .from('visits')
        .update({'notes': visit.notes, 'section_data': visit.sectionData})
        .eq('id', visit.id!)
        .eq('client_id', validClientId);
  }

  Future<void> deleteVisit(Visit visit, Object clientId) {
    final validClientId = clientId.toString();
    if (visit.id == null) return Future<void>.value();
    return _client
        .from('visits')
        .delete()
        .eq('id', visit.id!)
        .eq('client_id', validClientId);
  }

  String? getImageObjectPath(String source) {
    final uri = Uri.tryParse(source);
    if (uri == null) return null;

    const marker = '/storage/v1/object/';
    final markerIndex = uri.path.indexOf(marker);
    if (markerIndex < 0) return null;

    var objectPath = uri.path.substring(markerIndex + marker.length);
    if (objectPath.startsWith('public/')) {
      objectPath = objectPath.substring('public/'.length);
    } else if (objectPath.startsWith('authenticated/')) {
      objectPath = objectPath.substring('authenticated/'.length);
    } else if (objectPath.startsWith('sign/')) {
      objectPath = objectPath.substring('sign/'.length);
    }
    if (objectPath.startsWith('images/')) {
      objectPath = objectPath.substring('images/'.length);
    }
    return objectPath.isEmpty ? null : objectPath;
  }

  Future<Uint8List> downloadImage(String source) {
    final objectPath = getImageObjectPath(source);
    if (objectPath == null) {
      throw Exception('Unable to determine the Storage object path.');
    }
    return _client.storage.from('images').download(objectPath);
  }

  Future<String?> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    required Object? clientId,
    required Object? visitId,
  }) async {
    final extension = fileName.contains('.')
        ? '.${fileName.split('.').last.toLowerCase()}'
        : '.jpg';
    final safeExtension = RegExp(r'^\.[a-z0-9]+$').hasMatch(extension)
        ? extension
        : '.jpg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final objectPath = '$userId/$clientId/$visitId/$timestamp$safeExtension';

    await _client.storage
        .from('images')
        .uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(
            contentType: safeExtension == '.png'
                ? 'image/png'
                : safeExtension == '.webp'
                ? 'image/webp'
                : 'image/jpeg',
            upsert: false,
          ),
        );
    return _client.storage.from('images').getPublicUrl(objectPath);
  }

  Future<String> createReadableUrl(String source) async {
    final objectPath = getImageObjectPath(source);
    if (objectPath == null) return source;
    return _client.storage
        .from('images')
        .createSignedUrl(objectPath, 7 * 24 * 60 * 60);
  }

  Future<void> deleteImage(String source) {
    final objectPath = getImageObjectPath(source);
    if (objectPath == null) {
      throw Exception('Unable to determine the Storage object path.');
    }
    return _client.storage.from('images').remove([objectPath]).then((_) {});
  }
}
