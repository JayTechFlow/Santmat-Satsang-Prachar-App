import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:santmat_satsang_prachar/core/auth/permission_context.dart';
import 'package:santmat_satsang_prachar/core/auth/permission_engine.dart';
import 'package:santmat_satsang_prachar/features/authentication/domain/entities/google_login_result.dart';
import 'package:santmat_satsang_prachar/features/authentication/domain/entities/session_model.dart';
import 'package:santmat_satsang_prachar/features/authentication/domain/entities/user_entity.dart';
import 'package:santmat_satsang_prachar/features/authentication/presentation/pages/login_page.dart';
import 'package:santmat_satsang_prachar/features/authentication/presentation/providers/auth_state_provider.dart';

class StubLoginNotifier extends AuthStateNotifier {
  bool signInWithGoogleCalled = false;
  int callCount = 0;
  Completer<GoogleLoginResult>? pendingResult;
  GoogleLoginResult resultToReturn = const GoogleLoginResult.success(
    UserEntity(
      id: 'google_uid_123',
      email: 'test@example.com',
      displayName: 'Test User',
      isAnonymous: false,
    ),
  );

  @override
  AsyncValue<SessionModel> build() {
    return const AsyncValue.data(SessionModel(isFirstLaunch: false));
  }

  @override
  Future<GoogleLoginResult> signInWithGoogle() async {
    signInWithGoogleCalled = true;
    callCount++;
    if (pendingResult != null) return pendingResult!.future;
    return resultToReturn;
  }
}

class StubPermissionNotifier extends PermissionContextNotifier {
  @override
  PermissionContext? build() => null;
}

void main() {
  Widget wrap(StubLoginNotifier notifier) {
    return ProviderScope(
      overrides: [
        authStateProvider.overrideWith(() => notifier),
        permissionContextProvider.overrideWith(() => StubPermissionNotifier()),
      ],
      child: const MaterialApp(home: LoginPage()),
    );
  }

  group('LoginPage — Google Auth widget contract', () {
    testWidgets(
      'Renders Santmat Satsang Prachar title, Welcome back, and Continue with Google button',
      (tester) async {
        await tester.pumpWidget(wrap(StubLoginNotifier()));

        expect(find.text('Santmat Satsang Prachar'), findsOneWidget);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(find.text('First time here? Complete Profile'), findsOneWidget);

        // Phone fields and passwords must NOT be present
        expect(find.widgetWithText(TextFormField, '6-digit OTP'), findsNothing);
        expect(find.text('Send OTP'), findsNothing);
      },
    );

    testWidgets('Tapping Continue with Google triggers signInWithGoogle', (
      tester,
    ) async {
      final notifier = StubLoginNotifier();
      await tester.pumpWidget(wrap(notifier));

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();

      expect(notifier.signInWithGoogleCalled, isTrue);
    });

    testWidgets('Google button prevents duplicate taps and becomes retryable', (
      tester,
    ) async {
      final notifier = StubLoginNotifier()
        ..pendingResult = Completer<GoogleLoginResult>();
      await tester.pumpWidget(wrap(notifier));
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(notifier.callCount, 1);
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      notifier.pendingResult!.complete(
        GoogleLoginResult.failure(Exception('private implementation detail')),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('private implementation detail'),
        findsNothing,
      );
      expect(find.textContaining('Please try again'), findsWidgets);
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(notifier.callCount, 2);
    });

    testWidgets(
      'Account reauthentication failure is not shown as user cancellation',
      (tester) async {
        final notifier = StubLoginNotifier()
          ..resultToReturn = const GoogleLoginResult.failure(
            GoogleSignInException(
              code: GoogleSignInExceptionCode.canceled,
              description: '[16] Account reauth failed.',
            ),
          );
        await tester.pumpWidget(wrap(notifier));
        await tester.tap(find.text('Continue with Google'));
        await tester.pumpAndSettle();

        expect(find.textContaining('could not be completed'), findsOneWidget);
        expect(find.textContaining('was canceled'), findsNothing);
        expect(find.textContaining('Account reauth failed'), findsNothing);
      },
    );

    testWidgets('Secondary profile action navigates to registration', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
          GoRoute(
            path: '/register',
            builder: (_, _) =>
                const Scaffold(body: Text('Registration screen')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(() => StubLoginNotifier()),
            permissionContextProvider.overrideWith(
              () => StubPermissionNotifier(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('First time here? Complete Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Registration screen'), findsOneWidget);
      router.dispose();
    });
  });
}
