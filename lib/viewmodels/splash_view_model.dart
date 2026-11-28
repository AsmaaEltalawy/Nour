import 'package:flutter/animation.dart';
import 'package:nour/repositories/auth_repository.dart';

class SplashViewModel {
  SplashViewModel({
    required TickerProvider vsync,
    required this.onComplete,
    AuthRepository? authRepository,
  }) : _authRepository = authRepository ?? AuthRepository() {
    loadingController = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    titleController =
        AnimationController(
            vsync: vsync,
            duration: const Duration(milliseconds: 1900),
          )
          ..addStatusListener(_handleTitleStatus)
          ..forward();
  }

  final VoidCallback onComplete;
  final AuthRepository _authRepository;
  late final AnimationController loadingController;
  late final AnimationController titleController;

  bool get hasAuthenticatedUser => _authRepository.currentUser != null;

  void _handleTitleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) onComplete();
  }

  void dispose() {
    loadingController.dispose();
    titleController.dispose();
  }
}
