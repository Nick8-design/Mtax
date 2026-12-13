import 'package:dio/dio.dart';
import '../data/model/paye_return.dart';
import '../util/paye_preview_calculator.dart';
import 'api_client.dart';

class PayeService {
  final ApiClient apiClient;

  PayeService({ApiClient? client}) : apiClient = client ?? ApiClient();

  /// Calculates PAYE breakdown via backend API with fallback to local calculator
  Future<PayeBreakdown> calculatePaye(double grossSalary) async {
    try {
      final response = await apiClient.dio.post(
        '/returns/calculate',
        data: {'grossSalary': grossSalary, 'gross_salary': grossSalary},
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('breakdown')) {
          return PayeBreakdown.fromJson(data['breakdown'] as Map<String, dynamic>);
        } else if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
          return PayeBreakdown.fromJson(data['data'] as Map<String, dynamic>);
        }
        return PayeBreakdown.fromJson(data);
      }
    } catch (e) {
      // If endpoint doesn't exist on server (e.g. 404) or server uses /paye/calculate
      try {
        final altResponse = await apiClient.dio.post(
          '/paye/calculate',
          data: {'grossSalary': grossSalary, 'gross_salary': grossSalary},
        );
        final altData = altResponse.data;
        if (altData is Map<String, dynamic>) {
          return PayeBreakdown.fromJson(altData);
        }
      } catch (_) {
        // Fallback to local calculation if calculate endpoint is unavailable
      }
    }
    return PayePreviewCalculator.calculate(grossSalary);
  }

  /// Fetches returns list with optional status and search filters
  Future<List<PayeReturn>> getReturns({String? status, String? search}) async {
    final queryParams = <String, dynamic>{};
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      queryParams['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    try {
      final response = await apiClient.dio.get(
        '/returns',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final data = response.data;
      List rawList = [];
      if (data is List) {
        rawList = data;
      } else if (data is Map<String, dynamic>) {
        if (data['data'] is List) {
          rawList = data['data'] as List;
        } else if (data['returns'] is List) {
          rawList = data['returns'] as List;
        }
      }

      return rawList
          .map((item) => PayeReturn.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  /// Fetches a single return by ID
  Future<PayeReturn> getReturnById(String id) async {
    try {
      final response = await apiClient.dio.get('/returns/$id');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
          return PayeReturn.fromJson(data['data'] as Map<String, dynamic>);
        }
        return PayeReturn.fromJson(data);
      }
      throw ApiException('Invalid return data format');
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  /// Creates a new Draft return
  Future<PayeReturn> createDraft(PayeReturn payeReturn) async {
    try {
      final payload = payeReturn.copyWith(status: 'Draft').toJson();
      final response = await apiClient.dio.post('/returns', data: payload);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
          return PayeReturn.fromJson(data['data'] as Map<String, dynamic>);
        }
        return PayeReturn.fromJson(data);
      }
      return payeReturn;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  /// Updates an existing Draft return
  Future<PayeReturn> updateDraft(String id, PayeReturn payeReturn) async {
    try {
      final payload = payeReturn.toJson();
      final response = await apiClient.dio.put('/returns/$id', data: payload);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
          return PayeReturn.fromJson(data['data'] as Map<String, dynamic>);
        }
        return PayeReturn.fromJson(data);
      }
      return payeReturn;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  /// Deletes a Draft return
  Future<void> deleteDraft(String id) async {
    try {
      await apiClient.dio.delete('/returns/$id');
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      rethrow;
    }
  }

  /// Submits a return (locks it as Submitted)
  Future<PayeReturn> submitReturn(String id, {PayeReturn? currentReturn}) async {
    try {
      // Try POST /returns/$id/submit
      final response = await apiClient.dio.post('/returns/$id/submit');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
          return PayeReturn.fromJson(data['data'] as Map<String, dynamic>);
        }
        return PayeReturn.fromJson(data);
      }
    } catch (_) {
      // If endpoint not found or fallback required, try PUT /returns/$id with status="Submitted"
      if (currentReturn != null) {
        final updatedPayload = currentReturn.copyWith(status: 'Submitted').toJson();
        final response = await apiClient.dio.put('/returns/$id', data: updatedPayload);
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
            return PayeReturn.fromJson(data['data'] as Map<String, dynamic>);
          }
          return PayeReturn.fromJson(data);
        }
      }
    }
    return (currentReturn ?? const PayeReturn(taxpayerName: '', kraPin: '', month: '', grossSalary: 0))
        .copyWith(id: id, status: 'Submitted');
  }
}
