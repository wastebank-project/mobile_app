import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:waste_app/domain/network.dart';
import 'package:waste_app/presentation/widgets/no_internet_dialog.dart';

void main() {
  test('SocketException becomes NoInternetException and triggers callback',
      () async {
    var calls = 0;
    final client = NetworkAwareClient(
      onNoInternet: () => calls++,
      inner: MockClient((_) async => throw const SocketException(
          "Failed host lookup: 'backend-banksampah-api.vercel.app'")),
    );

    await http.runWithClient(() async {
      await expectLater(
        http.post(Uri.parse('https://backend-banksampah-api.vercel.app/auth/login')),
        throwsA(isA<NoInternetException>().having(
            (e) => e.toString(), 'message', 'Tidak ada koneksi internet')),
      );
    }, () => client);
    expect(calls, 1);
  });

  test('normal responses pass through untouched', () async {
    var calls = 0;
    final client = NetworkAwareClient(
      onNoInternet: () => calls++,
      inner: MockClient((_) async => http.Response('ok', 200)),
    );
    final res = await http.runWithClient(
        () => http.get(Uri.parse('https://example.com')), () => client);
    expect(res.body, 'ok');
    expect(calls, 0);
  });

  testWidgets('dialog shows once even when several requests fail',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      navigatorKey: NoInternetDialog.navigatorKey,
      home: const Scaffold(),
    ));

    NoInternetDialog.show();
    NoInternetDialog.show();
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(NoInternetDialog), findsNothing);

    // Can open again after closing.
    NoInternetDialog.show();
    await tester.pumpAndSettle();
    expect(find.byType(NoInternetDialog), findsOneWidget);
  });
}
