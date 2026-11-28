import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nour/models/visit.dart';
import 'package:nour/viewmodels/client_visits_view_model.dart';

enum ClientVisitsStatus { loading, loaded, failure }

class ClientVisitsState {
  const ClientVisitsState({
    required this.status,
    required this.visits,
    this.selectedVisit,
    this.errorMessage,
  });

  const ClientVisitsState.loading()
    : this(status: ClientVisitsStatus.loading, visits: const []);

  final ClientVisitsStatus status;
  final List<Visit> visits;
  final Visit? selectedVisit;
  final String? errorMessage;

  bool get isLoading => status == ClientVisitsStatus.loading;

  ClientVisitsState copyWith({
    ClientVisitsStatus? status,
    List<Visit>? visits,
    Visit? selectedVisit,
    String? errorMessage,
    bool clearSelectedVisit = false,
    bool clearError = false,
  }) {
    return ClientVisitsState(
      status: status ?? this.status,
      visits: visits ?? this.visits,
      selectedVisit: clearSelectedVisit
          ? null
          : selectedVisit ?? this.selectedVisit,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class ClientVisitsCubit extends Cubit<ClientVisitsState> {
  ClientVisitsCubit({required String storageKey, required Object? clientId})
    : _viewModel = ClientVisitsViewModel(
        storageKey: storageKey,
        clientId: clientId,
      ),
      super(const ClientVisitsState.loading()) {
    _viewModel.addListener(_syncState);
    _syncState();
  }

  final ClientVisitsViewModel _viewModel;

  List<Visit> get visits => state.visits;
  Visit? get selectedVisit => state.selectedVisit;
  bool get isLoading => state.isLoading;

  Future<void> loadVisits() => _viewModel.loadVisits();

  Future<void> addVisit(String type) async {
    await _viewModel.addVisit(type);
    _syncState();
  }

  Future<void> updateSection(
    Visit visit,
    String key,
    Map<String, String> values,
  ) async {
    await _viewModel.updateSection(visit, key, values);
    _syncState();
  }

  Future<void> deleteVisit(Visit visit) async {
    await _viewModel.deleteVisit(visit);
    _syncState();
  }

  void selectVisit(Visit? visit) {
    _viewModel.selectedVisit = visit;
    _syncState();
  }

  void _syncState() {
    if (isClosed) return;
    emit(
      ClientVisitsState(
        status: _viewModel.isLoading
            ? ClientVisitsStatus.loading
            : _viewModel.errorMessage == null
            ? ClientVisitsStatus.loaded
            : ClientVisitsStatus.failure,
        visits: _viewModel.visits,
        selectedVisit: _viewModel.selectedVisit,
        errorMessage: _viewModel.errorMessage,
      ),
    );
  }

  @override
  Future<void> close() {
    _viewModel.removeListener(_syncState);
    _viewModel.dispose();
    return super.close();
  }
}
