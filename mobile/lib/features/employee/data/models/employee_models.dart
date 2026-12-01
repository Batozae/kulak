/// Model data kasir sesuai UserResource (02 §4).
class CashierModel {
  final int id;
  final int businessId;
  final String role;
  final String name;
  final String username;
  final bool isActive;
  final bool mustChangePin;
  final bool hasPin;

  const CashierModel({
    required this.id,
    required this.businessId,
    required this.role,
    required this.name,
    required this.username,
    required this.isActive,
    required this.mustChangePin,
    required this.hasPin,
  });

  factory CashierModel.fromJson(Map<String, dynamic> json) {
    return CashierModel(
      id: (json['id'] as num).toInt(),
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      role: json['role'] as String? ?? 'cashier',
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      mustChangePin: json['must_change_pin'] as bool? ?? false,
      hasPin: json['has_pin'] as bool? ?? false,
    );
  }
}

/// Hasil pembuatan kasir baru yang membawa PIN sementara satu kali tampil.
class CreateCashierResult {
  final CashierModel cashier;
  final String tempPin;

  const CreateCashierResult({
    required this.cashier,
    required this.tempPin,
  });
}

/// Model tarif upah & komisi kasir sesuai CashierPaySettingResource.
class CashierPaySettingModel {
  final int id;
  final int userId;
  final int businessId;
  final int hourlyRate;
  final double commissionPct;
  final DateTime? effectiveFrom;

  const CashierPaySettingModel({
    required this.id,
    required this.userId,
    required this.businessId,
    required this.hourlyRate,
    required this.commissionPct,
    this.effectiveFrom,
  });

  factory CashierPaySettingModel.fromJson(Map<String, dynamic> json) {
    return CashierPaySettingModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      businessId: (json['business_id'] as num?)?.toInt() ?? 0,
      hourlyRate: (json['hourly_rate'] as num?)?.toInt() ?? 0,
      commissionPct: (json['commission_pct'] as num?)?.toDouble() ?? 0.0,
      effectiveFrom: json['effective_from'] != null
          ? DateTime.tryParse(json['effective_from'] as String)
          : null,
    );
  }
}

/// Model absensi kasir sesuai AttendanceResource (02 §4).
class AttendanceModel {
  final int id;
  final int? userId;
  final String userName;
  final DateTime clockIn;
  final DateTime? clockOut;
  final int? durationMinutes;
  final String? note;

  const AttendanceModel({
    required this.id,
    this.userId,
    required this.userName,
    required this.clockIn,
    this.clockOut,
    this.durationMinutes,
    this.note,
  });

  bool get isOpen => clockOut == null;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return AttendanceModel(
      id: (json['id'] as num).toInt(),
      userId: (user?['id'] as num?)?.toInt(),
      userName: user?['name'] as String? ?? '-',
      clockIn: DateTime.parse(json['clock_in'] as String),
      clockOut: json['clock_out'] != null
          ? DateTime.tryParse(json['clock_out'] as String)
          : null,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
      note: json['note'] as String?,
    );
  }
}

/// Hasil paginasi daftar absensi dari GET /attendance.
class AttendancePageModel {
  final List<AttendanceModel> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final String? from;
  final String? to;

  const AttendancePageModel({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    this.from,
    this.to,
  });

  factory AttendancePageModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return AttendancePageModel(
      items: raw
          .map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? raw.length,
      from: meta['from'] as String?,
      to: meta['to'] as String?,
    );
  }
}

/// Ringkasan absensi per kasir dari GET /reports/attendance.
class AttendanceReportItemModel {
  final int userId;
  final String userName;
  final int daysPresent;
  final int totalMinutes;
  final int openCount;

  const AttendanceReportItemModel({
    required this.userId,
    required this.userName,
    required this.daysPresent,
    required this.totalMinutes,
    required this.openCount,
  });

  factory AttendanceReportItemModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return AttendanceReportItemModel(
      userId: (user?['id'] as num?)?.toInt() ?? 0,
      userName: user?['name'] as String? ?? '-',
      daysPresent: (json['days_present'] as num?)?.toInt() ?? 0,
      totalMinutes: (json['total_minutes'] as num?)?.toInt() ?? 0,
      openCount: (json['open_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Detail per shift dalam laporan upah & komisi (GET /reports/commissions).
class CommissionShiftRowModel {
  final int shiftId;
  final DateTime? openedAt;
  final DateTime? closedAt;
  final double hours;
  final int hourlyRate;
  final double commissionPct;
  final int omzet;
  final int wage;
  final int commission;
  final int totalPay;
  final bool noPaySetting;

  const CommissionShiftRowModel({
    required this.shiftId,
    this.openedAt,
    this.closedAt,
    required this.hours,
    required this.hourlyRate,
    required this.commissionPct,
    required this.omzet,
    required this.wage,
    required this.commission,
    required this.totalPay,
    required this.noPaySetting,
  });

  factory CommissionShiftRowModel.fromJson(Map<String, dynamic> json) {
    return CommissionShiftRowModel(
      shiftId: (json['shift_id'] as num?)?.toInt() ?? 0,
      openedAt: json['opened_at'] != null
          ? DateTime.tryParse(json['opened_at'] as String)
          : null,
      closedAt: json['closed_at'] != null
          ? DateTime.tryParse(json['closed_at'] as String)
          : null,
      hours: (json['hours'] as num?)?.toDouble() ?? 0.0,
      hourlyRate: (json['hourly_rate'] as num?)?.toInt() ?? 0,
      commissionPct: (json['commission_pct'] as num?)?.toDouble() ?? 0.0,
      omzet: (json['omzet'] as num?)?.toInt() ?? 0,
      wage: (json['wage'] as num?)?.toInt() ?? 0,
      commission: (json['commission'] as num?)?.toInt() ?? 0,
      totalPay: (json['total_pay'] as num?)?.toInt() ?? 0,
      noPaySetting: json['no_pay_setting'] as bool? ?? false,
    );
  }
}

/// Rekap upah & komisi per kasir dari GET /reports/commissions.
class CommissionUserReportModel {
  final int userId;
  final String userName;
  final int shifts;
  final double hours;
  final int omzet;
  final int wage;
  final int commission;
  final int totalPay;
  final List<CommissionShiftRowModel> rows;

  const CommissionUserReportModel({
    required this.userId,
    required this.userName,
    required this.shifts,
    required this.hours,
    required this.omzet,
    required this.wage,
    required this.commission,
    required this.totalPay,
    required this.rows,
  });

  bool get hasNoPaySetting => rows.any((r) => r.noPaySetting);

  factory CommissionUserReportModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final rawRows = json['rows'] as List<dynamic>? ?? const [];
    return CommissionUserReportModel(
      userId: (user?['id'] as num?)?.toInt() ?? 0,
      userName: user?['name'] as String? ?? '-',
      shifts: (json['shifts'] as num?)?.toInt() ?? 0,
      hours: (json['hours'] as num?)?.toDouble() ?? 0.0,
      omzet: (json['omzet'] as num?)?.toInt() ?? 0,
      wage: (json['wage'] as num?)?.toInt() ?? 0,
      commission: (json['commission'] as num?)?.toInt() ?? 0,
      totalPay: (json['total_pay'] as num?)?.toInt() ?? 0,
      rows: rawRows
          .map(
            (e) => CommissionShiftRowModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

/// Respons lengkap GET /reports/commissions.
class CommissionsReportModel {
  final List<CommissionUserReportModel> items;
  final int totalPayAll;
  final String? from;
  final String? to;

  const CommissionsReportModel({
    required this.items,
    required this.totalPayAll,
    this.from,
    this.to,
  });

  factory CommissionsReportModel.fromJson(Map<String, dynamic> body) {
    final raw = body['data'] as List<dynamic>? ?? const [];
    final meta = body['meta'] as Map<String, dynamic>? ?? const {};
    return CommissionsReportModel(
      items: raw
          .map(
            (e) =>
                CommissionUserReportModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      totalPayAll: (meta['total_pay_all'] as num?)?.toInt() ?? 0,
      from: meta['from'] as String?,
      to: meta['to'] as String?,
    );
  }
}
