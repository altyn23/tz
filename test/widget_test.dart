import 'package:dd_doctors_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('shows doctors catalog shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DoctorsApp()));

    expect(find.text('Врачи'), findsWidgets);
    expect(find.text('Поиск по имени врача'), findsOneWidget);
  });
}
