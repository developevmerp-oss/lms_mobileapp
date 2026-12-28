import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../storage/token_storage.dart';

enum PaymentOutcome {
  success,
  cancelled,
  failed,
}

class PaymentResult {
  final PaymentOutcome outcome;
  final String message;
  final String? orderId;
  final String? paymentId;
  final Map<String, dynamic>? verifyData;

  const PaymentResult({
    required this.outcome,
    required this.message,
    this.orderId,
    this.paymentId,
    this.verifyData,
  });

  bool get isSuccess => outcome == PaymentOutcome.success;
  bool get isCancelled => outcome == PaymentOutcome.cancelled;
  bool get isFailed => outcome == PaymentOutcome.failed;

  factory PaymentResult.success({
    required String message,
    String? orderId,
    String? paymentId,
    Map<String, dynamic>? verifyData,
  }) =>
      PaymentResult(
        outcome: PaymentOutcome.success,
        message: message,
        orderId: orderId,
        paymentId: paymentId,
        verifyData: verifyData,
      );

  factory PaymentResult.cancelled(String message, {String? orderId}) =>
      PaymentResult(
        outcome: PaymentOutcome.cancelled,
        message: message,
        orderId: orderId,
      );

  factory PaymentResult.failed(String message, {String? orderId}) =>
      PaymentResult(
        outcome: PaymentOutcome.failed,
        message: message,
        orderId: orderId,
      );
}

class RazorpayPaymentService {
  Razorpay? _razorpay;
  Completer<PaymentResult>? _activeCompleter;

  String? _activeOrderId;
  num _activeAmount = 0;
  String _activeTierCode = 'L0';
  String _activeTierName = 'Fast Track';
  String? _activeCourseId;
  String _activeEmail = '';
  String _activeName = '';
  String _activePhone = '';
  bool _activeIsInstallment = false;
  String? _activePlanId;
  String? _activePlanName;
  String? _activePlanFrequency;
  num? _activeInstallmentAmount;
  int? _activeTotalInstallments;
  String? _activeExistingPlanId;

  Future<PaymentResult> startPayment({
    required num amount,
    required String tierCode,
    required String tierName,
    String? courseId,
    required String customerEmail,
    required String customerName,
    String? customerPhone,
    bool isInstallment = false,
    String? planId,
    String? planName,
    String? planFrequency,
    num? installmentAmount,
    int? totalInstallments,
    String? existingPlanId,
    String? description,
  }) async {
    if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
      return PaymentResult.failed('A payment is already in progress.');
    }

    final cleanEmail = customerEmail.trim().toLowerCase();
    if (cleanEmail.isEmpty) {
      return PaymentResult.failed(
        'Your account email is missing. Please update your profile before making a payment.',
      );
    }

    final cleanName =
        customerName.trim().isNotEmpty ? customerName.trim() : 'Art Student';
    final cleanPhone = _sanitizePhone(customerPhone);

    // 1. Create order on backend (logged as 'pending' and validated authoritatively)
    String orderId;
    int amountInPaise;
    String currency;
    String keyId;

    try {
      final orderBody = <String, dynamic>{
        'amount': amount,
        'currency': 'INR',
        'tierCode': tierCode,
        'tierName': tierName,
        'customerEmail': cleanEmail,
        'customerPhone': cleanPhone,
        'customerName': cleanName,
        if (courseId != null && courseId.isNotEmpty) 'courseId': courseId,
        if (isInstallment) 'isInstallment': true,
        if (existingPlanId != null && existingPlanId.isNotEmpty)
          'existingPlanId': existingPlanId,
      };

      final orderRes = await ApiClient.post(
        Endpoints.createOrder,
        body: orderBody,
      );

      final dynamic parsed = _tryDecodeJson(orderRes.body);
      final map = parsed is Map<String, dynamic> ? parsed : <String, dynamic>{};

      if (orderRes.statusCode < 200 ||
          orderRes.statusCode >= 300 ||
          map['orderId'] == null) {
        final errMsg = map['message']?.toString() ??
            'Could not initiate payment order with gateway.';
        return PaymentResult.failed(errMsg);
      }

      orderId = map['orderId'].toString();
      amountInPaise = (map['amount'] is num)
          ? (map['amount'] as num).round()
          : (amount * 100).round();
      currency = (map['currency']?.toString() ?? 'INR').toUpperCase();
      keyId = map['keyId']?.toString() ?? '';

      if (keyId.isEmpty) {
        // Fallback to /payments/key if keyId wasn't included
        final keyRes = await ApiClient.get(Endpoints.paymentKey);
        final keyData = _tryDecodeJson(keyRes.body);
        if (keyData is Map<String, dynamic>) {
          keyId = keyData['keyId']?.toString() ?? '';
        }
      }

      if (keyId.isEmpty) {
        return PaymentResult.failed(
          'Payment gateway is currently unavailable. Please contact support.',
          orderId: orderId,
        );
      }
    } catch (e) {
      return PaymentResult.failed(
        'Network error while initiating payment. Please check your connection.',
      );
    }

    // Store active metadata for verification callback
    _activeOrderId = orderId;
    _activeAmount = amount;
    _activeTierCode = tierCode;
    _activeTierName = tierName;
    _activeCourseId = courseId;
    _activeEmail = cleanEmail;
    _activeName = cleanName;
    _activePhone = cleanPhone;
    _activeIsInstallment = isInstallment;
    _activePlanId = planId;
    _activePlanName = planName;
    _activePlanFrequency = planFrequency;
    _activeInstallmentAmount = installmentAmount;
    _activeTotalInstallments = totalInstallments;
    _activeExistingPlanId = existingPlanId;

    _initRazorpay();
    _activeCompleter = Completer<PaymentResult>();

    bool hasCompletedBefore = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      hasCompletedBefore =
          prefs.getBool('razorpay_first_purchase_done_$cleanEmail') ?? false;
    } catch (_) {}

    final options = <String, dynamic>{
      'key': keyId,
      'amount': amountInPaise,
      'currency': currency,
      'name': 'Ravishing Art Hub',
      'description': description ?? '$tierName ($tierCode)',
      if (orderId.startsWith('order_')) 'order_id': orderId,
      'prefill': {
        'name': cleanName,
        'email': cleanEmail,
        if (cleanPhone.isNotEmpty) 'contact': cleanPhone,
      },
      'notes': {
        'tierCode': tierCode,
        'tierName': tierName,
        if (courseId != null && courseId.isNotEmpty) 'courseId': courseId,
      },
      'theme': {
        'color': '#C4431D',
      },
      'remember_customer': hasCompletedBefore,
      'retry': {
        'enabled': false,
      },
      'modal': {
        'confirm_close': false,
      },
    };

    try {
      _razorpay!.open(options);
    } catch (e) {
      _completeSafely(
        PaymentResult.failed(
          'Could not open Razorpay checkout: $e',
          orderId: orderId,
        ),
      );
    }

    return _activeCompleter!.future;
  }

  void _initRazorpay() {
    _razorpay?.clear();
    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    _razorpay?.clear();
    _razorpay = null;
    final paymentId = response.paymentId ?? '';
    final orderId = (response.orderId != null && response.orderId!.isNotEmpty)
        ? response.orderId!
        : (_activeOrderId ?? '');
    final signature = response.signature ?? '';

    if (paymentId.isEmpty || orderId.isEmpty) {
      _completeSafely(
        PaymentResult.failed(
          'Missing payment confirmation from gateway.',
          orderId: orderId,
        ),
      );
      return;
    }

    try {
      final verifyBody = <String, dynamic>{
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
        'tierCode': _activeTierCode,
        'tierName': _activeTierName,
        'amount': _activeAmount,
        'email': _activeEmail,
        'name': _activeName,
        'phone': _activePhone,
        'paymentMethod': 'Online / Razorpay',
        'isInstallment': _activeIsInstallment,
        if (_activeCourseId != null && _activeCourseId!.isNotEmpty)
          'courseId': _activeCourseId,
        if (_activePlanId != null) 'planId': _activePlanId,
        if (_activePlanName != null) 'planName': _activePlanName,
        if (_activePlanFrequency != null) 'planFrequency': _activePlanFrequency,
        if (_activeInstallmentAmount != null)
          'installmentAmount': _activeInstallmentAmount,
        if (_activeTotalInstallments != null)
          'totalInstallments': _activeTotalInstallments,
        if (_activeExistingPlanId != null && _activeExistingPlanId!.isNotEmpty)
          'existingPlanId': _activeExistingPlanId,
      };

      final verifyRes = await ApiClient.post(
        Endpoints.verifyPayment,
        body: verifyBody,
      );

      final parsed = _tryDecodeJson(verifyRes.body);
      final data =
          parsed is Map<String, dynamic> ? parsed : <String, dynamic>{};

      if (verifyRes.statusCode >= 200 &&
          verifyRes.statusCode < 300 &&
          data['success'] == true) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(
            'razorpay_first_purchase_done_$_activeEmail',
            true,
          );
        } catch (_) {}
        final newToken = data['token']?.toString();
        if (newToken != null && newToken.isNotEmpty) {
          await TokenStorage.saveToken(newToken);
        }
        if (data['user'] is Map) {
          await TokenStorage.saveUser(jsonEncode(data['user']));
        }
        _completeSafely(
          PaymentResult.success(
            message: data['message']?.toString() ??
                'Payment verified and access unlocked!',
            orderId: orderId,
            paymentId: paymentId,
            verifyData: data,
          ),
        );
      } else {
        final msg = data['message']?.toString() ??
            'Payment verification failed. Please contact support.';
        _completeSafely(PaymentResult.failed(msg, orderId: orderId));
      }
    } catch (e) {
      _completeSafely(
        PaymentResult.failed(
          'Could not verify payment due to network error. If money was deducted, it will be reconciled automatically.',
          orderId: orderId,
        ),
      );
    }
  }

  Future<void> _handlePaymentError(PaymentFailureResponse response) async {
    _razorpay?.clear();
    _razorpay = null;
    final orderId = _activeOrderId ?? '';
    final isCancelled = response.code == Razorpay.PAYMENT_CANCELLED;
    final rawMessage = response.message?.trim() ?? '';
    final reason = rawMessage.isNotEmpty
        ? rawMessage
        : (isCancelled
            ? 'User cancelled Razorpay checkout'
            : 'Payment was declined or failed');

    await _recordFailure(
      orderId: orderId,
      status: isCancelled ? 'cancelled' : 'failed',
      reason: isCancelled ? 'User cancelled Razorpay checkout' : reason,
    );

    if (isCancelled) {
      _completeSafely(
        PaymentResult.cancelled(
          'Payment was cancelled. No charge was confirmed.',
          orderId: orderId,
        ),
      );
    } else {
      _completeSafely(
        PaymentResult.failed(
          reason,
          orderId: orderId,
        ),
      );
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('[Razorpay] External wallet selected: ${response.walletName}');
  }

  Future<void> _recordFailure({
    required String orderId,
    required String status,
    required String reason,
    String? paymentId,
  }) async {
    if (orderId.isEmpty) return;
    try {
      await ApiClient.post(
        Endpoints.recordPaymentFailure,
        body: {
          'orderId': orderId,
          'status': status,
          'reason': reason,
          if (paymentId != null && paymentId.isNotEmpty) 'paymentId': paymentId,
        },
      );
    } catch (_) {}
  }

  void _completeSafely(PaymentResult result) {
    if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
      _activeCompleter!.complete(result);
    }
  }

  String _sanitizePhone(String? raw) {
    if (raw == null) return '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      return digits.substring(digits.length - 10);
    }
    return '';
  }

  dynamic _tryDecodeJson(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }
}
