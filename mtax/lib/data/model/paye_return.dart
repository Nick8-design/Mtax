import 'package:flutter/foundation.dart';

@immutable
class PayeBreakdown {
  final double grossSalary;
  final double nssf;
  final double shif;
  final double housingLevy;
  final double taxablePay;
  final double taxBeforeRelief;
  final double personalRelief;
  final double payeDue;

  const PayeBreakdown({
    required this.grossSalary,
    required this.nssf,
    required this.shif,
    required this.housingLevy,
    required this.taxablePay,
    required this.taxBeforeRelief,
    required this.personalRelief,
    required this.payeDue,
  });

  factory PayeBreakdown.fromJson(Map<String, dynamic> json) {
    double parseDoubleVal(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    return PayeBreakdown(
      grossSalary: parseDoubleVal(
          json['grossSalary'] ?? json['gross_salary'] ?? json['gross']),
      nssf: parseDoubleVal(
          json['nssf'] ?? json['nssfDeduction'] ?? json['nssf_deduction']),
      shif: parseDoubleVal(
          json['shif'] ?? json['shifDeduction'] ?? json['shif_deduction'] ?? json['nhif']),
      housingLevy: parseDoubleVal(json['housingLevy'] ??
          json['housing_levy'] ??
          json['housingLevyDeduction'] ??
          json['housing_levy_deduction']),
      taxablePay: parseDoubleVal(
          json['taxablePay'] ?? json['taxable_pay'] ?? json['taxableSalary']),
      taxBeforeRelief: parseDoubleVal(json['taxBeforeRelief'] ??
          json['tax_before_relief'] ??
          json['grossTax'] ??
          json['gross_tax']),
      personalRelief: parseDoubleVal(json['personalRelief'] ??
          json['personal_relief'] ??
          json['relief'] ??
          2400.0),
      payeDue: parseDoubleVal(json['payeDue'] ??
          json['paye_due'] ??
          json['paye'] ??
          json['payeTax'] ??
          json['taxDue']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'grossSalary': grossSalary,
      'gross_salary': grossSalary,
      'nssf': nssf,
      'nssf_deduction': nssf,
      'shif': shif,
      'shif_deduction': shif,
      'housingLevy': housingLevy,
      'housing_levy': housingLevy,
      'taxablePay': taxablePay,
      'taxable_pay': taxablePay,
      'taxBeforeRelief': taxBeforeRelief,
      'tax_before_relief': taxBeforeRelief,
      'personalRelief': personalRelief,
      'personal_relief': personalRelief,
      'payeDue': payeDue,
      'paye_due': payeDue,
    };
  }

  PayeBreakdown copyWith({
    double? grossSalary,
    double? nssf,
    double? shif,
    double? housingLevy,
    double? taxablePay,
    double? taxBeforeRelief,
    double? personalRelief,
    double? payeDue,
  }) {
    return PayeBreakdown(
      grossSalary: grossSalary ?? this.grossSalary,
      nssf: nssf ?? this.nssf,
      shif: shif ?? this.shif,
      housingLevy: housingLevy ?? this.housingLevy,
      taxablePay: taxablePay ?? this.taxablePay,
      taxBeforeRelief: taxBeforeRelief ?? this.taxBeforeRelief,
      personalRelief: personalRelief ?? this.personalRelief,
      payeDue: payeDue ?? this.payeDue,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PayeBreakdown &&
          runtimeType == other.runtimeType &&
          grossSalary == other.grossSalary &&
          nssf == other.nssf &&
          shif == other.shif &&
          housingLevy == other.housingLevy &&
          taxablePay == other.taxablePay &&
          taxBeforeRelief == other.taxBeforeRelief &&
          personalRelief == other.personalRelief &&
          payeDue == other.payeDue;

  @override
  int get hashCode => Object.hash(
        grossSalary,
        nssf,
        shif,
        housingLevy,
        taxablePay,
        taxBeforeRelief,
        personalRelief,
        payeDue,
      );
}

@immutable
class PayeReturn {
  final String? id;
  final String taxpayerName;
  final String kraPin;
  final String? email;
  final String month;
  final double grossSalary;
  final String status; // 'Draft' or 'Submitted'
  final PayeBreakdown? breakdown;
  final String? createdAt;
  final String? updatedAt;
  final bool isSynced;
  final String? localId;
  final String? pendingAction; // 'create', 'update', 'delete'

  const PayeReturn({
    this.id,
    required this.taxpayerName,
    required this.kraPin,
    this.email,
    required this.month,
    required this.grossSalary,
    this.status = 'Draft',
    this.breakdown,
    this.createdAt,
    this.updatedAt,
    this.isSynced = true,
    this.localId,
    this.pendingAction,
  });

  bool get isSubmitted => status.toLowerCase() == 'submitted';
  bool get isDraft => status.toLowerCase() == 'draft';
  bool get isPendingSync => !isSynced;

  factory PayeReturn.fromJson(Map<String, dynamic> json) {
    double parseDoubleVal(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    PayeBreakdown? breakdownObj;
    if (json['breakdown'] is Map<String, dynamic>) {
      breakdownObj = PayeBreakdown.fromJson(json['breakdown'] as Map<String, dynamic>);
    } else if (json['payeBreakdown'] is Map<String, dynamic>) {
      breakdownObj = PayeBreakdown.fromJson(json['payeBreakdown'] as Map<String, dynamic>);
    } else if (json.containsKey('payeDue') || json.containsKey('paye_due') || json.containsKey('taxablePay')) {
      breakdownObj = PayeBreakdown.fromJson(json);
    }

    final rawId = json['id'] ?? json['_id'] ?? json['returnId'] ?? json['localId'];

    return PayeReturn(
      id: rawId?.toString(),
      taxpayerName: (json['full_name'] ??
              json['fullName'] ??
              json['taxpayerName'] ??
              json['taxpayer_name'] ??
              json['name'] ??
              '')
          .toString(),
      kraPin: (json['kra_pin'] ?? json['kraPin'] ?? json['pin'] ?? '').toString(),
      email: json['email']?.toString(),
      month: (json['tax_month'] ??
              json['taxMonth'] ??
              json['month'] ??
              json['return_month'] ??
              json['returnMonth'] ??
              '')
          .toString(),
      grossSalary: parseDoubleVal(
          json['gross_salary'] ?? json['grossSalary'] ?? json['gross']),
      status: (json['status'] ?? 'Draft').toString(),
      breakdown: breakdownObj,
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
      updatedAt: json['updatedAt']?.toString() ?? json['updated_at']?.toString(),
      isSynced: json['isSynced'] as bool? ?? true,
      localId: json['localId']?.toString(),
      pendingAction: json['pendingAction']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'full_name': taxpayerName,
      'fullName': taxpayerName,
      'taxpayerName': taxpayerName,
      'taxpayer_name': taxpayerName,
      'kra_pin': kraPin,
      'kraPin': kraPin,
      'pin': kraPin,
      'tax_month': month,
      'taxMonth': month,
      'return_month': month,
      'returnMonth': month,
      'month': month,
      'gross_salary': grossSalary,
      'grossSalary': grossSalary,
      'email': email,
      'status': status,
      'isSynced': isSynced,
    };
    if (id != null) {
      map['id'] = id;
      map['_id'] = id;
    }
    if (localId != null) map['localId'] = localId;
    if (pendingAction != null) map['pendingAction'] = pendingAction;
    if (breakdown != null) {
      map['breakdown'] = breakdown!.toJson();
    }
    if (createdAt != null) map['createdAt'] = createdAt;
    if (updatedAt != null) map['updatedAt'] = updatedAt;
    return map;
  }

  PayeReturn copyWith({
    String? id,
    String? taxpayerName,
    String? kraPin,
    String? email,
    String? month,
    double? grossSalary,
    String? status,
    PayeBreakdown? breakdown,
    String? createdAt,
    String? updatedAt,
    bool? isSynced,
    String? localId,
    String? pendingAction,
  }) {
    return PayeReturn(
      id: id ?? this.id,
      taxpayerName: taxpayerName ?? this.taxpayerName,
      kraPin: kraPin ?? this.kraPin,
      email: email ?? this.email,
      month: month ?? this.month,
      grossSalary: grossSalary ?? this.grossSalary,
      status: status ?? this.status,
      breakdown: breakdown ?? this.breakdown,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      localId: localId ?? this.localId,
      pendingAction: pendingAction ?? this.pendingAction,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PayeReturn &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          taxpayerName == other.taxpayerName &&
          kraPin == other.kraPin &&
          email == other.email &&
          month == other.month &&
          grossSalary == other.grossSalary &&
          status == other.status &&
          breakdown == other.breakdown &&
          isSynced == other.isSynced &&
          localId == other.localId &&
          pendingAction == other.pendingAction;

  @override
  int get hashCode => Object.hash(
        id,
        taxpayerName,
        kraPin,
        email,
        month,
        grossSalary,
        status,
        breakdown,
        isSynced,
        localId,
        pendingAction,
      );
}
