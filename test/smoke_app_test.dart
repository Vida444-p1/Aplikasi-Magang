import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aplikasi_magang/main.dart';
import 'package:aplikasi_magang/providers/auth_provider.dart';

class _FakeAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  _FakeAuthNotifier() : super(AuthState());

  @override
  Future<void> init() async {}

  @override
  Future<bool> login(String email, String password) async => false;

  @override
  Future<bool> loginWithGoogle({String? role}) async => false;

  @override
  Future<void> logout() async {}

  @override
  void switchDemoRole(String role) {}
}

void main() {
  testWidgets('Smoke test AplikasiMagangApp builds LoginScreen without Stack Overflow', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier()),
        ],
        child: const AplikasiMagangApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun'), findsOneWidget);
  });
}
