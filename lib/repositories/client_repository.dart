import 'package:nour/models/client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClientRepository {
  ClientRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Client>> getClients() async {
    final rows = await _client.from('clients').select().order('name');
    return rows.map((row) => Client.fromMap(row)).toList();
  }

  Future<void> createClient(Client client) {
    return _client.from('clients').insert(client.toMap());
  }

  Future<void> updateClient(Client client) {
    if (client.id == null) {
      throw Exception('Cannot update client without a valid ID.');
    }
    return _client.from('clients').update(client.toMap()).eq('id', client.id!);
  }

  Future<void> deleteClient(Client client) {
    if (client.id == null) {
      throw Exception('Cannot delete client without a valid ID.');
    }
    return _client.from('clients').delete().eq('id', client.id!);
  }
}
