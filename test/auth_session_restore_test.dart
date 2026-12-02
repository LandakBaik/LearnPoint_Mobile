import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/auth_gate_screen.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/siswa/navigation/siswa_main_shell.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/statistik/providers/statistics_provider.dart';
import 'package:learnpoint_mobile/shared/models/user_model.dart';

void main() {
  UserModel makeSiswaUser({String name = 'Budi Siswa'}) {
    return UserModel(
      id: 10,
      name: name,
      username: '2025001',
      email: 'budi@example.com',
      role: 'siswa',
      status: 'aktif',
      siswa: SiswaData(id: 101, nis: '2025001', namaSiswa: name),
    );
  }

  group('AuthService.restoreSession', () {
    test('returns unauthenticated when no token is stored', () async {
      var meCalled = false;

      final result = await AuthService.restoreSession(
        getToken: () async => null,
        fetchMe: () async {
          meCalled = true;
          throw UnimplementedError();
        },
      );

      expect(result.authenticated, isFalse);
      expect(result.user, isNull);
      expect(meCalled, isFalse);
    });

    test('returns authenticated and saves user when /me succeeds', () async {
      UserModel? savedUser;
      var fcmRegistered = false;

      final result = await AuthService.restoreSession(
        getToken: () async => 'valid-token',
        saveUser: (user) async => savedUser = user,
        registerDeviceToken: () async => fcmRegistered = true,
        fetchMe: () async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/me'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'user': {
                'id': 10,
                'name': 'Siti Siswa',
                'username': '2025002',
                'email': 'siti@example.com',
                'role': 'siswa',
                'status': 'aktif',
              },
            },
          },
        ),
      );

      expect(result.authenticated, isTrue);
      expect(result.isOfflineFallback, isFalse);
      expect(result.user?.name, 'Siti Siswa');
      expect(savedUser?.username, '2025002');
      expect(fcmRegistered, isTrue);
    });

    test('clears auth and rejects cached user when /me returns 401', () async {
      var authCleared = false;

      final result = await AuthService.restoreSession(
        getToken: () async => 'revoked-token',
        getCachedUser: () async => makeSiswaUser(),
        clearAuth: () async => authCleared = true,
        fetchMe: () async => throw DioException(
          requestOptions: RequestOptions(path: '/me'),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: '/me'),
            statusCode: 401,
            data: {'message': 'Unauthenticated.'},
          ),
        ),
      );

      expect(authCleared, isTrue);
      expect(result.authenticated, isFalse);
      expect(result.user, isNull);
      expect(result.message, 'Unauthenticated.');
    });

    test('falls back to cached user when offline', () async {
      final cached = makeSiswaUser(name: 'Offline Siswa');

      final result = await AuthService.restoreSession(
        getToken: () async => 'valid-token',
        getCachedUser: () async => cached,
        fetchMe: () async => throw DioException(
          requestOptions: RequestOptions(path: '/me'),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(result.authenticated, isTrue);
      expect(result.isOfflineFallback, isTrue);
      expect(result.user?.name, 'Offline Siswa');
    });
  });

  group('AuthGateScreen', () {
    Widget buildHarness(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => NotificationProvider()),
          ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ChangeNotifierProvider(create: (_) => StatisticsProvider()),
        ],
        child: MaterialApp(home: child),
      );
    }

    testWidgets('navigates to Login when session is not authenticated',
        (tester) async {
      await tester.pumpWidget(
        buildHarness(
          AuthGateScreen(
            loadCustomBaseUrl: () async => null,
            restoreSession: () async => const SessionRestoreResult(
              authenticated: false,
              message: 'Sesi Anda telah berakhir, silakan masuk kembali.',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(Login), findsOneWidget);
      expect(find.text('Sesi Anda telah berakhir, silakan masuk kembali.'),
          findsOneWidget);
    });

    testWidgets('navigates to BottomNavSiswa when session is authenticated',
        (tester) async {
      var pendingNavigationConsumed = false;
      final profileProvider = ProfileProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
            ChangeNotifierProvider.value(value: profileProvider),
            ChangeNotifierProvider(create: (_) => StatisticsProvider()),
          ],
          child: MaterialApp(
            home: AuthGateScreen(
              loadCustomBaseUrl: () async => null,
              restoreSession: () async => SessionRestoreResult(
                authenticated: true,
                user: makeSiswaUser(name: 'Auto Login Siswa'),
              ),
              consumePendingNavigation: () async {
                pendingNavigationConsumed = true;
              },
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(BottomNavSiswa), findsOneWidget);
      expect(profileProvider.profile?.nama, 'Auto Login Siswa');
      expect(pendingNavigationConsumed, isTrue);
    });
  });
}
