import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/shared/widgets/app_shell.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_bloc.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_state.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  static const double logoSize = 160;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SplashBloc, SplashState>(
      listener: (context, state) {
        print("the state: $state");
        // Navigator.pushReplacementNamed(context, '/login');
        if (state is SplashAuthenticated) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => AppShell()),
          );
        } else if (state is SplashUnauthenticated) {
          if (kIsWeb) {
            Navigator.pushReplacementNamed(context, '/login');
          } else {
            Navigator.pushReplacementNamed(context, '/welcome');
          }
        }
      },

      builder: (context, state) {
        final dots = state is SplashLoading ? state.dotCount : 0;
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/images/Appicon.png', width: 60),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    // We light up the dots sequentially to indicate loading
                    final isActive = index <= (dots - 1);
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive 
                            ? const Color(0xfff50083) 
                            : const Color(0xfff50083).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
