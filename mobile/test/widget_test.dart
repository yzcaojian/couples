import 'package:couples_app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to login screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: CouplesApp()),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('💕 情侣互动'), findsOneWidget);
    expect(find.text('登录'), findsOneWidget);
  });
}
