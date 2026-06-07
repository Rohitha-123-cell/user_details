import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_details/features/auth/screens/auth_gate.dart';

void main() {
  testWidgets('shows Supabase setup instructions', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SupabaseSetupScreen()));

    expect(find.text('Connect Supabase'), findsOneWidget);
    expect(find.textContaining('flutter run'), findsOneWidget);
  });
}
