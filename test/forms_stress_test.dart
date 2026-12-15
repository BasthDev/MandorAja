import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mandoraja/core/math/rab_calculator.dart';
import 'package:mandoraja/core/types/service_result.dart';
import 'package:mandoraja/core/utils/phone_formatter.dart';
import 'package:mandoraja/core/widgets/otp_pin_input.dart';
import 'package:mandoraja/features/client/create_project_sheet.dart';
import 'package:mandoraja/features/client/project_detail_screen.dart';
import 'package:mandoraja/main.dart';
import 'package:mandoraja/models/project_model.dart';
import 'package:mandoraja/services/supabase_service.dart';

class _FakeErrorSupabaseService implements SupabaseService {
  @override
  Future<List<String>> getSignedPhotoUrls(List<String> paths) async {
    return paths.map((p) => 'https://example.com/$p').toList();
  }

  @override
  Future<ServiceResult<void>> createProjectRequest({
    required String title,
    required String category,
    required String description,
    required String address,
    required double latitude,
    required double longitude,
    List<XFile> photos = const [],
  }) async {
    return const ServiceErr('Koneksi ke server gagal (500)');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Form & Core Stress Tests', () {
    test('Stress test: RabCalculator 10,000 items (< 50ms)', () {
      final items = List.generate(
        10000,
        (i) => RabItemInput(
          name: 'Item $i',
          qty: 2.5,
          unit: 'm2',
          unitPriceIdr: 125000,
        ),
      );
      final sw = Stopwatch()..start();
      final total = RabCalculator.calculateRabTotalIdr(items);
      sw.stop();
      // ignore: avoid_print
      print('[BENCHMARK] RabCalculator 10,000 items: ${sw.elapsedMilliseconds}ms (${sw.elapsedMicroseconds}µs)');
      expect(total, 3125000000);
      expect(sw.elapsedMilliseconds, lessThan(50));
    });

    test('Stress test: normalizeIndonesianPhone 10,000 numbers (< 50ms)', () {
      String? last;
      final sw = Stopwatch()..start();
      for (var i = 0; i < 10000; i++) {
        last = normalizeIndonesianPhone('081234567890');
      }
      sw.stop();
      // ignore: avoid_print
      print('[BENCHMARK] normalizeIndonesianPhone 10,000 numbers: ${sw.elapsedMilliseconds}ms (${sw.elapsedMicroseconds}µs)');
      expect(last, '6281234567890');
      expect(sw.elapsedMilliseconds, lessThan(50));
    });

    testWidgets('CreateProjectSheet partial validation & small viewport (360x640)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: CreateProjectSheet(onCreated: () {}),
            ),
          ),
        ),
      );

      // Fill only title (partial form)
      await tester.enterText(
        find.widgetWithText(TextField, 'Judul Proyek (mis. Renovasi Dapur)'),
        'Renovasi Kamar Mandi',
      );
      await tester.ensureVisible(find.text('Kirim Permintaan Survei'));
      await tester.tap(find.text('Kirim Permintaan Survei'));
      await tester.pumpAndSettle();

      expect(find.text('Deskripsi minimal 5 karakter.'), findsOneWidget);
    });

    testWidgets('CreateProjectSheet displays inline API error on backend failure',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseServiceProvider.overrideWithValue(_FakeErrorSupabaseService()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CreateProjectSheet(onCreated: () {}),
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Judul Proyek (mis. Renovasi Dapur)'),
        'Renovasi Atap',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Deskripsi Pekerjaan'),
        'Ganti genteng bocor seluruh rumah',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Alamat Lengkap & Patokan'),
        'Jl. Merdeka No. 10, Jakarta',
      );

      await tester.ensureVisible(find.text('Kirim Permintaan Survei'));
      await tester.tap(find.text('Kirim Permintaan Survei'));
      await tester.pumpAndSettle();

      expect(find.text('Koneksi ke server gagal (500)'), findsOneWidget);
    });

    testWidgets('OtpPinInput accepts 6 digits and triggers onCompleted',
        (tester) async {
      String? completedCode;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpPinInput(
              onChanged: (_) {},
              onCompleted: (code) => completedCode = code,
            ),
          ),
        ),
      );

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(6));

      await tester.enterText(fields.first, '916755');
      await tester.pump();

      expect(completedCode, '916755');
    });

    testWidgets('ProjectDetailScreen handles empty photoPaths without crash',
        (tester) async {
      final project = ProjectModel(
        id: 'p1',
        clientId: 'c1',
        title: 'Renovasi Kosong',
        category: 'Renovasi',
        description: 'Tanpa foto',
        address: 'Jl. Test No. 1',
        latitude: -6.2,
        longitude: 106.8,
        status: ProjectStatus.pendingSurvey,
        createdAt: DateTime(2026, 12, 15),
        photoPaths: const [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseServiceProvider.overrideWithValue(_FakeErrorSupabaseService()),
          ],
          child: MaterialApp(home: ProjectDetailScreen(project: project)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Renovasi Kosong'), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
    });

    testWidgets('ProjectDetailScreen renders 1 photo in PageView',
        (tester) async {
      final project = ProjectModel(
        id: 'p2',
        clientId: 'c1',
        title: 'Renovasi 1 Foto',
        category: 'Renovasi',
        description: 'Satu foto',
        address: 'Jl. Test No. 2',
        latitude: -6.2,
        longitude: 106.8,
        status: ProjectStatus.pendingSurvey,
        createdAt: DateTime(2026, 12, 15),
        photoPaths: const ['p2/c1/1.jpg'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseServiceProvider.overrideWithValue(_FakeErrorSupabaseService()),
          ],
          child: MaterialApp(home: ProjectDetailScreen(project: project)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PageView), findsOneWidget);
    });

    testWidgets('ProjectDetailScreen swipes between multiple photos',
        (tester) async {
      final project = ProjectModel(
        id: 'p3',
        clientId: 'c1',
        title: 'Renovasi Multi Foto',
        category: 'Renovasi',
        description: 'Tiga foto',
        address: 'Jl. Test No. 3',
        latitude: -6.2,
        longitude: 106.8,
        status: ProjectStatus.pendingSurvey,
        createdAt: DateTime(2026, 12, 15),
        photoPaths: const ['p3/c1/1.jpg', 'p3/c1/2.jpg', 'p3/c1/3.jpg'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseServiceProvider.overrideWithValue(_FakeErrorSupabaseService()),
          ],
          child: MaterialApp(home: ProjectDetailScreen(project: project)),
        ),
      );
      await tester.pumpAndSettle();

      final pageView = find.byType(PageView);
      expect(pageView, findsOneWidget);

      await tester.drag(pageView, const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(pageView, findsOneWidget);
    });
  });
}
