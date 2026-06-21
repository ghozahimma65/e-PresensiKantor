// Widget test untuk E-Presensi Corporate
import 'package:flutter_test/flutter_test.dart';
import 'package:geopresen/main.dart';

void main() {
  testWidgets('E-Presensi app smoke test', (WidgetTester tester) async {
    // Verifikasi bahwa EPresensiApp dapat di-render tanpa error
    await tester.pumpWidget(const EPresensiApp());
    expect(find.byType(EPresensiApp), findsOneWidget);
  });
}
