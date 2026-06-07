enum DocumentType { aadhaar, pan, passport, drivingLicense, unknown }

extension DocumentTypeLabel on DocumentType {
  String get label => switch (this) {
    DocumentType.aadhaar => 'Aadhaar',
    DocumentType.pan => 'PAN',
    DocumentType.passport => 'Passport',
    DocumentType.drivingLicense => 'Driving License',
    DocumentType.unknown => 'Unknown ID',
  };

  String get value => switch (this) {
    DocumentType.aadhaar => 'aadhaar',
    DocumentType.pan => 'pan',
    DocumentType.passport => 'passport',
    DocumentType.drivingLicense => 'driving_license',
    DocumentType.unknown => 'unknown',
  };

  static DocumentType fromValue(String? value) {
    return switch (value) {
      'aadhaar' => DocumentType.aadhaar,
      'pan' => DocumentType.pan,
      'passport' => DocumentType.passport,
      'driving_license' || 'dl' => DocumentType.drivingLicense,
      _ => DocumentType.unknown,
    };
  }
}

class IdCard {
  const IdCard({
    this.id,
    this.userId,
    required this.documentType,
    this.name,
    this.idNumber,
    this.dob,
    this.fatherName,
    this.address,
    this.gender,
    this.mobile,
    this.nationality,
    this.issueDate,
    this.expiryDate,
    this.faceDetected,
    this.qualityWarning,
    required this.rawText,
    this.createdAt,
  });

  final String? id;
  final String? userId;
  final DocumentType documentType;
  final String? name;
  final String? idNumber;
  final String? dob;
  final String? fatherName;
  final String? address;
  final String? gender;
  final String? mobile;
  final String? nationality;
  final String? issueDate;
  final String? expiryDate;
  final bool? faceDetected;
  final String? qualityWarning;
  final String rawText;
  final DateTime? createdAt;

  Map<String, dynamic> toInsertJson({required String userId}) {
    return {
      'user_id': userId,
      'document_type': documentType.value,
      'name': name,
      'id_number': idNumber,
      'dob': dob,
      'raw_text': rawText,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'document_type': documentType.value,
      'name': name,
      'id_number': idNumber,
      'dob': dob,
      'father_name': fatherName,
      'address': address,
      'gender': gender,
      'mobile': mobile,
      'nationality': nationality,
      'issue_date': issueDate,
      'expiry_date': expiryDate,
      'face_detected': faceDetected,
      'quality_warning': qualityWarning,
      'raw_text': rawText,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  factory IdCard.fromJson(Map<String, dynamic> json) {
    return IdCard(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      documentType: DocumentTypeLabel.fromValue(
        json['document_type'] as String?,
      ),
      name: json['name'] as String?,
      idNumber: json['id_number'] as String?,
      dob: json['dob'] as String?,
      fatherName: json['father_name'] as String?,
      address: json['address'] as String?,
      gender: json['gender'] as String?,
      mobile: json['mobile'] as String?,
      nationality: json['nationality'] as String?,
      issueDate: json['issue_date'] as String?,
      expiryDate: json['expiry_date'] as String?,
      faceDetected: json['face_detected'] as bool?,
      qualityWarning: json['quality_warning'] as String?,
      rawText: json['raw_text'] as String? ?? '',
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }

  IdCard copyWith({
    String? id,
    String? userId,
    DocumentType? documentType,
    String? name,
    String? idNumber,
    String? dob,
    String? fatherName,
    String? address,
    String? gender,
    String? mobile,
    String? nationality,
    String? issueDate,
    String? expiryDate,
    bool? faceDetected,
    String? qualityWarning,
    String? rawText,
    DateTime? createdAt,
  }) {
    return IdCard(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      documentType: documentType ?? this.documentType,
      name: name ?? this.name,
      idNumber: idNumber ?? this.idNumber,
      dob: dob ?? this.dob,
      fatherName: fatherName ?? this.fatherName,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      mobile: mobile ?? this.mobile,
      nationality: nationality ?? this.nationality,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      faceDetected: faceDetected ?? this.faceDetected,
      qualityWarning: qualityWarning ?? this.qualityWarning,
      rawText: rawText ?? this.rawText,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
