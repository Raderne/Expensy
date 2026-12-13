import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../domain/receipt.dart';

class ReceiptRepository {
  final Dio _dio;
  const ReceiptRepository(this._dio);

  /// Sends [jpeg] to be read. The server doesn't keep it. Throws
  /// [ReceiptException] when there is nothing to fill in.
  Future<ReceiptScan> read(Uint8List jpeg, {CancelToken? cancel}) async {
    final Response<Map<String, dynamic>> res;
    try {
      res = await _dio.post<Map<String, dynamic>>(
        '/me/receipts/scan',
        data: jpeg,
        cancelToken: cancel,
        options: Options(
          contentType: 'image/jpeg',
          sendTimeout: const Duration(seconds: 40),
          receiveTimeout: const Duration(seconds: 40),
        ),
      );
    } on DioException catch (e) {
      throw ReceiptException(
        e.response == null
            ? ReceiptProblem.offline
            : ReceiptProblem.unavailable,
      );
    }
    if (res.statusCode == 200) {
      return ReceiptScan.fromJson(res.data!['receipt'] as Map<String, dynamic>);
    }
    throw ReceiptException(switch (res.statusCode) {
      422 => ReceiptProblem.unreadable,
      429 => ReceiptProblem.dailyLimit,
      _ => ReceiptProblem.unavailable,
    });
  }
}

final receiptRepositoryProvider = Provider<ReceiptRepository>(
  (ref) => ReceiptRepository(ref.watch(dioProvider)),
);
