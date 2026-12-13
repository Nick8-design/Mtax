import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mtax/data/model/user.dart';
import 'package:mtax/data/provider.dart';
import 'package:mtax/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthNotifier extends AuthNotifier {
  MockAuthNotifier(super.authService, super.ref) {
    state = const AuthState(
      isAuthenticated: true,
      isInitialized: true,
      user: User(id: 'test_1', fullName: 'Test User', email: 'test@example.com'),
      token: 'mock_token',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'mock_token',
      'cached_user': '{"id":"test_1","fullName":"Test User","email":"test@example.com"}',
    });
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://10.0.2.2:5000/api');
  });

  testWidgets('Returns list page displays header, search field, filter chips and FAB',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith((ref) {
            final authService = ref.watch(authServiceProvider);
            return MockAuthNotifier(authService, ref);
          }),
        ],
        child: const EtaxfilerPayeApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title
    expect(find.text('PAYE Returns Helper'), findsOneWidget);

    // Verify Search Hint
    expect(find.byType(TextField), findsOneWidget);

    // Verify Filter Chips
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);

    // Verify Floating Action Button
    expect(find.text('New Return'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
