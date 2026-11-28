import 'package:flutter/foundation.dart';
import 'package:nour/models/client.dart';
import 'package:nour/repositories/auth_repository.dart';
import 'package:nour/repositories/client_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    ClientRepository? clientRepository,
    AuthRepository? authRepository,
  }) : _clientRepository = clientRepository ?? ClientRepository(),
       _authRepository = authRepository ?? AuthRepository() {
    loadClients();
  }

  static const int homePage = 0;
  static const int clientsPage = 1;
  static const int profilePage = 2;

  final ClientRepository _clientRepository;
  final AuthRepository _authRepository;
  final List<Client> _clients = [];

  String searchQuery = '';
  int selectedPage = homePage;
  bool isLoadingClients = true;
  String? clientsError;

  List<Client> get clients => List.unmodifiable(_clients);
  String get userEmail =>
      _authRepository.currentUser?.email ?? 'Signed-in client';

  String addedTimeLabel(Client client) {
    final createdAt = client.createdAt;
    if (createdAt == null) return 'Added date unavailable';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final difference = today.difference(date).inDays;

    if (difference == 0) return 'Added today';
    if (difference == 1) return 'Added yesterday';
    return 'Added ${createdAt.day.toString().padLeft(2, '0')}/'
        '${createdAt.month.toString().padLeft(2, '0')}/'
        '${createdAt.year}';
  }

  String? validateClientField(
    String? value,
    String label, {
    bool phone = false,
    bool numeric = false,
  }) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return '$label is required';
    if (phone && !RegExp(r'^\d{11}$').hasMatch(input)) {
      return 'Phone number must be exactly 11 digits';
    }
    if (numeric && double.tryParse(input) == null) {
      return '$label must be a number';
    }
    return null;
  }

  Client createClient({
    Object? id,
    required String name,
    required String age,
    required String number,
    required String height,
    required String weight,
  }) {
    return Client(
      id: id,
      name: name.trim(),
      age: age.trim(),
      number: number.trim(),
      height: height.trim(),
      weight: weight.trim(),
    );
  }

  List<Client> get filteredClients {
    final query = searchQuery.toLowerCase().trim();
    if (query.isEmpty) return clients;
    return _clients.where((client) {
      return client.name.toLowerCase().contains(query) ||
          client.age.toLowerCase().contains(query) ||
          client.number.toLowerCase().contains(query) ||
          client.height.toLowerCase().contains(query) ||
          client.weight.toLowerCase().contains(query);
    }).toList();
  }

  void selectPage(int page) {
    selectedPage = page;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    searchQuery = value;
    notifyListeners();
  }

  Future<void> loadClients() async {
    isLoadingClients = true;
    clientsError = null;
    notifyListeners();
    try {
      final clients = await _clientRepository.getClients();
      _clients
        ..clear()
        ..addAll(clients);
    } catch (error, stackTrace) {
      debugPrint('Load clients error: $error');
      debugPrintStack(stackTrace: stackTrace);
      clientsError = 'Unable to load clients. Please try again.';
    } finally {
      isLoadingClients = false;
      notifyListeners();
    }
  }

  Future<Object?> saveClient(Client value, {Client? existing}) async {
    try {
      if (existing == null) {
        await _clientRepository.createClient(value);
      } else {
        await _clientRepository.updateClient(value);
      }
      await loadClients();
      if (clientsError != null) return Exception(clientsError!);
      return null;
    } catch (error) {
      debugPrint('Save client error: $error');
      return error;
    }
  }

  Future<Object?> deleteClient(Client client) async {
    try {
      await _clientRepository.deleteClient(client);
      await loadClients();
      if (clientsError != null) return Exception(clientsError!);
      return null;
    } catch (error) {
      debugPrint('Delete client error: $error');
      return error;
    }
  }

  Future<Object?> logout() async {
    try {
      await _authRepository.signOut();
      return null;
    } catch (error) {
      debugPrint('Logout error: $error');
      return error;
    }
  }

  Future<Object?> deleteAccount() async {
    try {
      await _authRepository.deleteAccount();
      try {
        await _authRepository.signOut(scope: SignOutScope.local);
      } catch (signOutError) {
        debugPrint('Post-delete sign out error: $signOutError');
      }
      return null;
    } catch (error) {
      debugPrint('Delete account error: $error');
      return error;
    }
  }
}
