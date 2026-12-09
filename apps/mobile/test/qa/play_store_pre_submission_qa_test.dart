import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santmat_satsang_prachar/core/error/user_facing_error.dart';
import 'package:santmat_satsang_prachar/features/authentication/domain/entities/session_model.dart';
import 'package:santmat_satsang_prachar/features/authentication/presentation/pages/login_page.dart';
import 'package:santmat_satsang_prachar/features/authentication/presentation/providers/auth_state_provider.dart';
import 'package:santmat_satsang_prachar/features/search/domain/entities/search_category_definition.dart';
import 'package:santmat_satsang_prachar/shared/design_system/components/ssp_error_state.dart';

class _IdleAuthNotifier extends AuthStateNotifier {
  @override
  AsyncValue<SessionModel> build() =>
      const AsyncValue.data(SessionModel(isFirstLaunch: false));
}

void main() {
  group(
    'White-Box: User-facing error sanitization (no raw exception leaks)',
    () {
      test(
        'redacts Exception, StateError, Firebase codes, and stack traces',
        () {
          const fallback = 'Safe fallback';
          expect(
            formatUserFacingError(
              Exception('secret-token-leak'),
              fallback: fallback,
            ),
            equals(fallback),
          );
          expect(
            formatUserFacingError(
              StateError('No signed-in account'),
              fallback: fallback,
            ),
            equals(fallback),
          );
          expect(
            formatUserFacingError(
              '[cloud_firestore/permission-denied] Missing permissions',
              fallback: fallback,
            ),
            contains('Permission denied'),
          );
          expect(
            formatUserFacingError(
              'SocketException: Failed host lookup',
              fallback: fallback,
            ),
            contains('Network unavailable'),
          );
          expect(
            formatUserFacingError(
              'line1\npackage:santmat/foo.dart:12',
              fallback: fallback,
            ),
            equals(fallback),
          );
        },
      );

      testWidgets(
        'SSPErrorState renders sanitized message without raw Exception leaks',
        (tester) async {
          final sanitized = formatUserFacingError(
            Exception('internal_uid_123_secret'),
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SSPErrorState(message: sanitized, onRetry: () {}),
              ),
            ),
          );

          expect(find.textContaining('internal_uid_123_secret'), findsNothing);
          expect(find.textContaining('Exception:'), findsNothing);
          expect(find.textContaining('Something went wrong'), findsWidgets);
        },
      );
    },
  );

  group('White-Box: Canonical Bhajan Category Registry', () {
    test('exposes exactly the 4 canonical categories and legacy alias', () {
      final labels = SearchCategories.all.map((c) => c.uiLabel).toList();
      expect(
        labels,
        equals(<String>['सभी भजन', 'शाही भजनावली', 'पदावली भजन', 'स्वागत गीत']),
      );
      expect(
        SearchCategories.shahiBhajanavali.canonicalDataValues,
        containsAll(<String>['शाही भजनावली', 'शाही भजनवाली']),
      );
      expect(
        SearchCategories.all.any((c) => c.uiLabel.toLowerCase() == 'general'),
        isFalse,
      );
    });
  });

  group('Black-Box: Small viewport & 1.5x font scale overflow checks', () {
    testWidgets(
      'LoginPage renders without RenderFlex overflow at 320x568 and 1.5x textScaler',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authStateProvider.overrideWith(_IdleAuthNotifier.new)],
            child: const MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: LoginPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SSPErrorState renders without overflow at 320x568 and 1.5x textScaler',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: Scaffold(
                body: Center(
                  child: SSPErrorState(
                    title: 'Connection lost',
                    message:
                        'Network unavailable. Please check your connection.',
                    onRetry: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SSPErrorState), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
