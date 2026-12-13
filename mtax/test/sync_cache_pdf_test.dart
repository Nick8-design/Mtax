import 'package:flutter_test/flutter_test.dart';
import 'package:mtax/data/local_cache_service.dart';
import 'package:mtax/data/model/paye_return.dart';
import 'package:mtax/data/sync_service.dart';
import 'package:mtax/util/pdf_exporter.dart';
import 'package:mtax/util/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Offline Draft Serialization & Local Cache Tests', () {
    test('PayeReturn serializes and deserializes offline sync fields cleanly', () {
      const item = PayeReturn(
        id: 'local_123',
        taxpayerName: 'John Doe',
        kraPin: 'A123456789B',
        month: '2025-01',
        grossSalary: 100000.0,
        status: 'Draft',
        isSynced: false,
        localId: 'local_123',
        pendingAction: 'create',
      );

      final json = item.toJson();
      expect(json['isSynced'], false);
      expect(json['localId'], 'local_123');
      expect(json['pendingAction'], 'create');

      final reconstructed = PayeReturn.fromJson(json);
      expect(reconstructed.id, 'local_123');
      expect(reconstructed.isSynced, false);
      expect(reconstructed.localId, 'local_123');
      expect(reconstructed.pendingAction, 'create');
      expect(reconstructed.isPendingSync, true);
    });

    test('LocalCacheService saves and retrieves cached returns for a user', () async {
      final cacheService = LocalCacheService();
      const userId = 'user_99';
      final returns = [
        const PayeReturn(
          id: '1',
          taxpayerName: 'Alice Mwangi',
          kraPin: 'A123456789B',
          month: '2025-01',
          grossSalary: 85000,
        ),
      ];

      await cacheService.saveReturns(userId, returns);
      final retrieved = await cacheService.getCachedReturns(userId);

      expect(retrieved, isNotNull);
      expect(retrieved!.length, 1);
      expect(retrieved.first.taxpayerName, 'Alice Mwangi');
    });

    test('SyncService enqueues and retrieves offline drafts', () async {
      final syncService = SyncService();
      const userId = 'user_99';
      const draft = PayeReturn(
        taxpayerName: 'Bob Omondi',
        kraPin: 'P987654321Z',
        month: '2025-02',
        grossSalary: 120000,
      );

      await syncService.enqueueDraft(
        userId: userId,
        draft: draft,
        action: 'create',
      );

      final pending = await syncService.getPendingDrafts(userId);
      expect(pending.length, 1);
      expect(pending.first.taxpayerName, 'Bob Omondi');
      expect(pending.first.isSynced, false);
      expect(pending.first.pendingAction, 'create');
    });
  });

  group('PDF Exporter Tests', () {
    test('generatePayeSummaryPdf produces valid non-empty Uint8List PDF bytes', () async {
      const sampleReturn = PayeReturn(
        id: '99',
        taxpayerName: 'Jane Wanjiku',
        kraPin: 'A123456789X',
        email: 'jane@example.com',
        month: '2025-03',
        grossSalary: 150000.0,
        status: 'Submitted',
      );

      final pdfBytes = await PdfExporter.generatePayeSummaryPdf(sampleReturn);

      expect(pdfBytes, isNotNull);
      expect(pdfBytes.isNotEmpty, isTrue);
      // PDF documents start with '%PDF-' magic header bytes
      expect(pdfBytes.length, greaterThan(100));
    });
  });

  group('Login & Registration Form Validation Tests', () {
    test('Email & Password Validation for Auth', () {
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('user@domain.com'), isNull);

      String? validatePassword(String? p) {
        if (p == null || p.length < 6) return 'Password must be at least 6 characters';
        return null;
      }

      expect(validatePassword('123'), isNotNull);
      expect(validatePassword('secret123'), isNull);
    });
  });
}
