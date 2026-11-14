// bloc/splash_bloc.dart
import 'package:bloc/bloc.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_event.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_state.dart';
import 'package:limlit_new/modules/onboarding/splash/domain/splash_repository.dart';

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  final SplashRepository repository;

  SplashBloc(this.repository) : super(SplashInitial()) {
    on<SplashStarted>(_onStarted);
  }

  Future<void> _onStarted(
    SplashStarted event,
    Emitter<SplashState> emit,
  ) async {
    final loggedIn = await repository.isLoggedIn();

    // 2-seconds total splash/branding delay (10 steps * 200ms)
    for (var i = 0; i < 10; i++) {
      emit(SplashLoading((i % 3) + 1));
      await Future.delayed(const Duration(milliseconds: 200));
    }

    final isSupported = await repository.isAppVersionSupported();
    if (!isSupported) {
      emit(SplashUpdateRequired());
      return;
    }

    if (loggedIn) {
      emit(SplashAuthenticated());
    } else {
      emit(SplashUnauthenticated());
    }
  }
}
