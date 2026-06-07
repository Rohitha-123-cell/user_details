
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/id_card.dart';
class OcrService {
  final TextRecognizer _recognizer =
    TextRecognizer(script: TextRecognitionScript.latin);
  Future<IdCard> scanImage(String imagePath, DocumentType requestedType) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _recognizer.processImage(inputImage);
    return _parseIdDocument(recognizedText.text, requestedType);
  }
  Future<void> dispose() => _recognizer.close();
  IdCard _parseIdDocument(String rawText, DocumentType requestedType) {
    final cleaned = _cleanOcrText(rawText);
    final aadhaarNumber = _extractAadhaarNumber(cleaned.searchText);
    final panNumber = _extractPanNumber(cleaned.searchText);
    final passportNumber = _extractPassportNumber(cleaned.searchText);
    final drivingLicenseNumber = _extractDrivingLicenseNumber(
      cleaned.searchText,
    );
    final documentType = _detectDocumentType(
      cleaned: cleaned,
      requestedType: requestedType,
      aadhaarNumber: aadhaarNumber,
      panNumber: panNumber,
      passportNumber: passportNumber,
      drivingLicenseNumber: drivingLicenseNumber,
    );
    final text = rawText.toUpperCase();
    bool isValid = false;

    switch (documentType) {
      // ================= AADHAAR =================
      case DocumentType.aadhaar:
        isValid =
            aadhaarNumber != null &&
            (text.contains('GOVERNMENT OF INDIA') ||
                text.contains('UNIQUE IDENTIFICATION AUTHORITY') ||
                text.contains('UIDAI') ||
                text.contains('AADHAAR'));
        break;

      // ================= PAN =================
      case DocumentType.pan:
        isValid =
            panNumber != null &&
            (text.contains('INCOME TAX') ||
                text.contains('PERMANENT ACCOUNT NUMBER'));
        break;

      // ================= PASSPORT =================
      case DocumentType.passport:
        isValid =
            passportNumber != null &&
            (text.contains('PASSPORT') || text.contains('REPUBLIC OF INDIA'));
        break;

      // ================= DRIVING LICENSE =================
      case DocumentType.drivingLicense:
        isValid =
            drivingLicenseNumber != null &&
            (text.contains('DRIVING LICENCE') ||
                text.contains('DRIVING LICENSE') ||
                text.contains('TRANSPORT DEPARTMENT'));
        break;

      default:
        isValid = false;
    }

    if (!isValid) {
      throw Exception(
        'Something went wrong. Please upload valid ${documentType.label} image.',
      );
    }
    if (documentType == DocumentType.aadhaar) {
      return _parseAadhaar(rawText, cleaned, aadhaarNumber);
    }

    if (documentType == DocumentType.passport) {
      return _parsePassport(rawText, cleaned, passportNumber);
    }

    if (documentType == DocumentType.drivingLicense) {
      return _parseDrivingLicense(rawText, cleaned, drivingLicenseNumber);
    }

    return _parsePan(rawText, cleaned, panNumber);
  }

  IdCard _parseAadhaar(
    String rawText,
    _CleanedOcr cleaned,
    String? aadhaarNumber,
  ) {
    final lines = cleaned.lines;
    final text = cleaned.searchText;
    final fatherName = _extractFatherName(lines, DocumentType.aadhaar);

    return IdCard(
      documentType: DocumentType.aadhaar,
      name: _extractAadhaarName(lines),
      idNumber: aadhaarNumber,
      dob: _extractDob(text),
      fatherName: fatherName,
      address: _extractAadhaarAddress(lines),
      gender: _extractGender(text),
      mobile: _extractMobile(text),
      rawText: rawText,
    );
  }

  IdCard _parsePan(String rawText, _CleanedOcr cleaned, String? panNumber) {
    final lines = cleaned.lines;
    final text = cleaned.searchText;

    return IdCard(
      documentType: DocumentType.pan,
      name: _extractPanName(lines),
      idNumber: panNumber,
      dob: _extractDob(text),
      fatherName: _extractFatherName(lines, DocumentType.pan),
      mobile: _extractMobile(text),
      rawText: rawText,
    );
  }

  IdCard _parsePassport(
    String rawText,
    _CleanedOcr cleaned,
    String? passportNumber,
  ) {
    final lines = cleaned.lines;
    final text = cleaned.searchText;

    return IdCard(
      documentType: DocumentType.passport,
      name: _extractPassportName(lines),
      idNumber: passportNumber,
      dob: _extractDob(text),

      address: _extractGenericAddress(lines),
      gender: _extractGender(text),
      nationality: _extractKeywordValue(text, ['nationality', 'country code']),
      issueDate: _extractDateAfter(text, ['date of issue', 'issue date']),
      expiryDate: _extractDateAfter(text, ['date of expiry', 'expiry date']),
      mobile: _extractMobile(text),
      rawText: rawText,
    );
  }

  IdCard _parseDrivingLicense(
    String rawText,
    _CleanedOcr cleaned,
    String? drivingLicenseNumber,
  ) {
    final lines = cleaned.lines;
    final text = cleaned.searchText;

    return IdCard(
      documentType: DocumentType.drivingLicense,
      name: _extractGenericName(lines),
      idNumber: drivingLicenseNumber,
      dob: _extractDob(text),

      address: _extractGenericAddress(lines),
      gender: _extractGender(text),
      mobile: _extractMobile(text),
      issueDate: _extractDateAfter(text, ['issue date', 'doi']),
      expiryDate: _extractDateAfter(text, [
        'valid till',
        'valid upto',
        'expiry',
      ]),
      rawText: rawText,
    );
  }

  _CleanedOcr _cleanOcrText(String rawText) {
    final normalized = rawText
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'[|•·]'), ' ')
        .replaceAll(RegExp(r'[^\S\n]+'), ' ')
        .replaceAll(RegExp(r'\n{2,}'), '\n');

    final lines = normalized
        .split('\n')
        .map(_cleanLine)
        .where((line) => line.isNotEmpty)
        .map(_fixCommonOcrErrors)
        .map((e) => e.replaceAll(RegExp(r'5/O', caseSensitive: false), 'S/O'))
        .map(
          (e) => e.replaceAll(RegExp(r'S/O', caseSensitive: false), 'Son Of'),
        )
        .map(
          (e) =>
              e.replaceAll(RegExp(r'D/O', caseSensitive: false), 'Daughter Of'),
        )
        .map(
          (e) => e.replaceAll(RegExp(r'W/O', caseSensitive: false), 'Wife Of'),
        )
        .map(
          (e) => e.replaceAll(RegExp(r'C/O', caseSensitive: false), 'Care Of'),
        )
        .where((line) => line.isNotEmpty)
        .toList();

    return _CleanedOcr(lines: lines, searchText: lines.join('\n'));
  }

  String _cleanLine(String value) {
    return value
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[^A-Za-z0-9+]+'), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9+),./:&\-\s]+$'), '')
        .trim();
  }

  String _fixCommonOcrErrors(String value) {
    final fixedKeywords = value
        .replaceAll(RegExp(r'\bD0B\b', caseSensitive: false), 'DOB')
        .replaceAll(RegExp(r'\bD\.0\.B\b', caseSensitive: false), 'DOB')
        .replaceAll(RegExp(r'\bM0B(?:ILE)?\b', caseSensitive: false), 'Mobile')
        .replaceAll(RegExp(r'\bFEMA1E\b', caseSensitive: false), 'Female')
        .replaceAll(RegExp(r'\bMA1E\b', caseSensitive: false), 'Male')
        .replaceAll(RegExp(r'\bG0VT\b', caseSensitive: false), 'Govt')
        .replaceAll(
          RegExp(r'\bG0VERNMENT\b', caseSensitive: false),
          'Government',
        )
        .replaceAll(RegExp(r'\bINDlA\b', caseSensitive: false), 'India');

    return fixedKeywords
        .split(' ')
        .map((part) => _looksNumericToken(part) ? _fixNumericToken(part) : part)
        .join(' ')
        .trim();
  }

  bool _looksNumericToken(String value) {
    final compact = value.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (compact.length < 4) return false;
    final numericLike = RegExp(r'[0-9OoIlZSsB]').allMatches(compact).length;
    return numericLike / compact.length >= 0.75;
  }

  String _fixNumericToken(String value) {
    return value
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[Il]'), '1')
        .replaceAll(RegExp(r'[Zz]'), '2')
        .replaceAll(RegExp(r'[Ss]'), '5')
        .replaceAll('B', '8');
  }

  DocumentType _detectDocumentType({
    required _CleanedOcr cleaned,
    required DocumentType requestedType,
    required String? aadhaarNumber,
    required String? panNumber,
    required String? passportNumber,
    required String? drivingLicenseNumber,
  }) {
    if (aadhaarNumber != null) return DocumentType.aadhaar;

    final lower = cleaned.searchText.toLowerCase();
    var aadhaarScore = 0;
    var panScore = 0;
    var passportScore = 0;
    var drivingLicenseScore = 0;

    if (lower.contains('aadhaar')) aadhaarScore += 6;
    if (lower.contains('uidai')) aadhaarScore += 5;
    if (lower.contains('unique identification')) aadhaarScore += 5;
    if (lower.contains('government of india')) aadhaarScore += 2;
    if (lower.contains('male') || lower.contains('female')) aadhaarScore += 2;
    if (lower.contains('address')) aadhaarScore += 2;

    if (panNumber != null) panScore += 7;
    if (lower.contains('income tax')) panScore += 5;
    if (lower.contains('permanent account')) panScore += 5;
    if (lower.contains('father')) panScore += 1;

    if (passportNumber != null) passportScore += 7;
    if (lower.contains('passport')) passportScore += 6;
    if (lower.contains('republic of india')) passportScore += 4;
    if (lower.contains('nationality')) passportScore += 2;
    if (lower.contains('place of birth')) passportScore += 2;

    if (drivingLicenseNumber != null) drivingLicenseScore += 7;
    if (lower.contains('driving licence') ||
        lower.contains('driving license')) {
      drivingLicenseScore += 6;
    }
    if (lower.contains('transport department')) drivingLicenseScore += 3;
    if (lower.contains('valid till') || lower.contains('valid upto')) {
      drivingLicenseScore += 2;
    }

    final scores = {
      DocumentType.aadhaar: aadhaarScore,
      DocumentType.pan: panScore,
      DocumentType.passport: passportScore,
      DocumentType.drivingLicense: drivingLicenseScore,
      DocumentType.unknown: 0,
    };
    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.value <= 0 ? requestedType : best.key;
  }

  String? _extractAadhaarName(List<String> lines) {
    final keywordName = _valueAfterKeyword(
      lines,
      RegExp(r'^(?:name|full name)\b', caseSensitive: false),
      maxLookAhead: 2,
    );
    if (_looksLikePersonName(keywordName)) return _titleCase(keywordName!);

    final dobIndex = _firstIndexMatching(lines, [
      RegExp(
        r'\b(dob|d\.o\.b|date of birth|birth|yob)\b',
        caseSensitive: false,
      ),
      RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{4}\b'),
      RegExp(r'\b\d{4}-\d{1,2}-\d{1,2}\b'),
    ]);
    final genderIndex = _firstIndexMatching(lines, [
      RegExp(r'\b(male|female|transgender)\b', caseSensitive: false),
    ]);
    final fatherIndex = _firstIndexMatching(lines, [
      RegExp(
        r"\b(father|guardian|son of|s\s*/\s*o|s/o|d\s*/\s*o|d/o|w\s*/\s*o|w/o|c\s*/\s*o|c/o)\b",
        caseSensitive: false,
      ),
    ]);
    final firstAnchor = [dobIndex, genderIndex, fatherIndex]
        .where((index) => index >= 0)
        .fold<int?>(
          null,
          (best, index) => best == null || index < best ? index : best,
        );

    final scored = <_ScoredValue>[];
    for (var i = 0; i < lines.length; i++) {
      final candidate = _stripCommonPrefixes(lines[i]);
      if (!_looksLikePersonName(candidate)) continue;
      if (_isBlockedNameLine(candidate)) continue;
      if (_looksLikeAddressLine(candidate)) continue;

      var score = 20;
      if (i <= 8) score += 14;
      if (_isMostlyUppercaseWords(candidate)) score += 8;
      if (candidate.split(RegExp(r'\s+')).length >= 2) score += 12;
      if (firstAnchor != null && i < firstAnchor) {
        score += (18 - (firstAnchor - i).abs()).clamp(0, 18);
      }
      if (_nearKeyword(lines, i, ['dob', 'date of birth', 'male', 'female'])) {
        score += 8;
      }

      scored.add(_ScoredValue(_titleCase(candidate), score));
    }

    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.first.value;
  }

  String? _extractPanName(List<String> lines) {
    final labelValue = _extractPanLabeledValue(lines, [
      RegExp(r'\bname\b', caseSensitive: false),
    ]);
    if (_looksLikePersonName(labelValue)) return _titleCase(labelValue!);

    final fatherIndex = _firstIndexMatching(lines, [
      RegExp(r"father'?s name|father name", caseSensitive: false),
    ]);
    final panIndex = lines.indexWhere(
      (line) => _extractPanNumber(line) != null,
    );
    final end = fatherIndex >= 0
        ? fatherIndex
        : panIndex >= 0
        ? panIndex
        : lines.length;

    final scored = <_ScoredValue>[];
    for (var i = 0; i < end; i++) {
      final candidate = _stripCommonPrefixes(lines[i]);
      if (!_looksLikePersonName(candidate)) continue;
      if (_isBlockedNameLine(candidate) || _looksLikePanHeading(candidate)) {
        continue;
      }

      var score = 20;
      if (i <= 8) score += 10;
      if (_isMostlyUppercaseWords(candidate)) score += 12;
      if (candidate.split(RegExp(r'\s+')).length >= 2) score += 10;
      scored.add(_ScoredValue(_titleCase(candidate), score));
    }

    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.first.value;
  }

  String? _extractFatherName(List<String> lines, DocumentType documentType) {
    // PAN - Already working
    if (documentType == DocumentType.pan) {
      final panFather = _extractPanLabeledValue(lines, [
        RegExp(r"father'?s name|father name", caseSensitive: false),
      ]);
      if (_looksLikePersonName(panFather)) return _titleCase(panFather!);
      return null;
    }

    // ================= AADHAAR =================
    final joined = lines.join('\n');

    final patterns = [
      RegExp(
        r"(?:father'?s name|father name|guardian|son of|s/o|d/o|w/o|c/o)[:\-\s]*([A-Za-z][A-Za-z .'-]{2,60})",
        caseSensitive: false,
      ),
      RegExp(
        r"(?:s/o|son of|daughter of|wife of|care of)[:\-\s]*([A-Za-z][A-Za-z .'-]{2,60})",
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(joined);
      if (match != null) {
        final value = _cleanPossibleName(match.group(1));
        if (_looksLikePersonName(value)) {
          return _titleCase(value!);
        }
      }
    }

    // Line by line fallback (most reliable for Aadhaar)
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];

      if (RegExp(
        r"father'?s name|father name|s/o|son of|guardian",
        caseSensitive: false,
      ).hasMatch(line)) {
        final sameLine = _cleanPossibleName(
          line.replaceFirst(
            RegExp(
              r".*(father'?s name|father name|s/o|son of|guardian)[:\-\s]*",
              caseSensitive: false,
            ),
            '',
          ),
        );
        if (_looksLikePersonName(sameLine)) return _titleCase(sameLine!);

        // Check next line
        if (i + 1 < lines.length) {
          final nextLine = _cleanPossibleName(lines[i + 1]);
          if (_looksLikePersonName(nextLine)) return _titleCase(nextLine!);
        }
      }
    }

    return null;
  }

  String? _extractAadhaarAddress(List<String> lines) {
    final explicit = _extractAddressAfterKeyword(lines);
    if (explicit != null) return explicit;

    final genderIndex = _firstIndexMatching(lines, [
      RegExp(r'\b(male|female|transgender)\b', caseSensitive: false),
    ]);
    final dobIndex = _firstIndexMatching(lines, [
      RegExp(
        r'\b(dob|d\.o\.b|date of birth|birth|yob)\b',
        caseSensitive: false,
      ),
      RegExp(r'\b\d{1,2}[/-]\d{1,2}[/-]\d{4}\b'),
      RegExp(r'\b\d{4}-\d{1,2}-\d{1,2}\b'),
    ]);
    final anchor = genderIndex >= 0
        ? genderIndex
        : dobIndex >= 0
        ? dobIndex
        : -1;

    if (anchor >= 0) {
      final collected = <String>[];
      for (var i = anchor + 1; i < lines.length && collected.length < 8; i++) {
        final line = _removeAddressPrefix(lines[i]);
        if (line.isEmpty) continue;
        if (_isAadhaarFooterOrSlogan(line)) {
          if (collected.isNotEmpty) break;
          continue;
        }
        if (_extractAadhaarNumber(line) != null) {
          if (collected.isNotEmpty) break;
          continue;
        }
        if (_looksLikeAddressLine(line)) {
          collected.add(line);
        } else if (collected.isNotEmpty && _mayContinueAddress(line)) {
          collected.add(line);
        } else if (collected.isNotEmpty) {
          break;
        }
        if (RegExp(r'\b\d{6}\b').hasMatch(line)) break;
      }

      final address = _finalizeAddress(collected);
      if (address != null) return address;
    }

    final pincodeIndex = lines.indexWhere(
      (line) => RegExp(r'\b\d{6}\b').hasMatch(line),
    );
    if (pincodeIndex == -1) return null;

    final collected = <String>[];
    for (var i = pincodeIndex; i >= 0 && collected.length < 7; i--) {
      final line = _removeAddressPrefix(lines[i]);
      if (line.isEmpty || _isAadhaarFooterOrSlogan(line)) continue;
      if (_extractAadhaarNumber(line) != null) {
        if (collected.isNotEmpty) break;
        continue;
      }
      if (_isAddressBoundary(line)) {
        if (collected.isNotEmpty) break;
        continue;
      }
      if (_looksLikeAddressLine(line) || i == pincodeIndex) {
        collected.insert(0, line);
      }
    }

    return _finalizeAddress(collected);
  }

  String? _extractAddressAfterKeyword(List<String> lines) {
    final start = lines.indexWhere(
      (line) => RegExp(
        r'\b(address|addr|residence|permanent address)\b',
        caseSensitive: false,
      ).hasMatch(line),
    );
    if (start == -1) return null;

    final collected = <String>[];
    final sameLine = _removeAddressPrefix(lines[start]);
    if (_looksLikeAddressLine(sameLine)) collected.add(sameLine);

    for (var i = start + 1; i < lines.length && collected.length < 8; i++) {
      final line = _removeAddressPrefix(lines[i]);
      if (line.isEmpty) continue;
      if (_isAadhaarFooterOrSlogan(line) ||
          _extractAadhaarNumber(line) != null) {
        if (collected.isNotEmpty) break;
        continue;
      }
      if (_looksLikeAddressLine(line) && !_isAadhaarFooterOrSlogan(line)) {
        collected.add(line);
      } else if (collected.isNotEmpty &&
          _mayContinueAddress(line) &&
          !_isAadhaarFooterOrSlogan(line)) {
        collected.add(line);
      } else if (collected.isNotEmpty) {
        break;
      }
      if (RegExp(r'\b\d{6}\b').hasMatch(line)) break;
    }

    return _finalizeAddress(collected);
  }

  String? _extractAadhaarNumber(String text) {
    final patterns = [
      RegExp(r'\b[2-9]\d{3}\s+\d{4}\s+\d{4}\b'),
      RegExp(r'\b[2-9]\d{3}[-.]\d{4}[-.]\d{4}\b'),
      RegExp(r'\b[2-9]\d{11}\b'),
    ];

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(text)) {
        final digits = match.group(0)?.replaceAll(RegExp(r'\D'), '');
        if (digits != null && _isValidAadhaarCandidate(digits)) {
          return _formatAadhaar(digits);
        }
      }
    }

    return null;
  }

  bool _isValidAadhaarCandidate(String digits) {
    if (digits.length != 12) return false;
    if (digits.startsWith('0') || digits.startsWith('1')) return false;
    if (RegExp(r'^(\d)\1{11}$').hasMatch(digits)) return false;
    return true;
  }

  String _formatAadhaar(String digits) {
    return '${digits.substring(0, 4)} ${digits.substring(4, 8)} '
        '${digits.substring(8, 12)}';
  }

  String? _extractPanNumber(String text) {
    final patterns = [
      RegExp(r'\b[A-Z]{5}[0-9]{4}[A-Z]\b', caseSensitive: false),
      RegExp(
        r'\b[A-Z]{3}[PCHFATBLJG][A-Z][0-9]{4}[A-Z]\b',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final value = pattern.firstMatch(text)?.group(0);
      if (value != null) return value.toUpperCase();
    }

    return null;
  }

  String? _extractPassportNumber(String text) {
    final patterns = [
      RegExp(r'\b[A-Z][0-9]{7}\b', caseSensitive: false),
      RegExp(
        r'(?:passport\s*(?:no|number)?)[^\w]*([A-Z][0-9]{7})',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      final value = match?.group(match.groupCount >= 1 ? 1 : 0);
      if (value != null) return value.toUpperCase();
    }

    return null;
  }

  String? _extractDrivingLicenseNumber(String text) {
    final patterns = [
      RegExp(
        r'\b[A-Z]{2}[-\s]?\d{2}[-\s]?\d{4}[-\s]?\d{7}\b',
        caseSensitive: false,
      ),
      RegExp(r'\b[A-Z]{2}\d{13}\b', caseSensitive: false),
      RegExp(
        r'(?:dl\s*(?:no|number)?|licence\s*no|license\s*no)[^\w]*([A-Z]{2}[-\s]?\d{2}[-\s]?\d{4}[-\s]?\d{7})',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      final value = match?.group(match.groupCount >= 1 ? 1 : 0);
      if (value != null) {
        return value.replaceAll(RegExp(r'\s+'), '').toUpperCase();
      }
    }

    return null;
  }

  String? _extractDob(String text) {
    final patterns = [
      RegExp(
        r'(?:dob|d\.o\.b|date of birth|birth date|yob)[^\d]*(\d{1,2}[/-]\d{1,2}[/-]\d{4})',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:dob|d\.o\.b|date of birth|birth date)[^\d]*(\d{4}-\d{1,2}-\d{1,2})',
        caseSensitive: false,
      ),
      RegExp(r'\b(\d{1,2}[/-]\d{1,2}[/-]\d{4})\b'),
      RegExp(r'\b(\d{4}-\d{1,2}-\d{1,2})\b'),
    ];

    for (final pattern in patterns) {
      final value = pattern.firstMatch(text)?.group(1);
      if (value != null) return _toIsoDate(value);
    }

    return null;
  }

  String? _extractGender(String text) {
    final patterns = [
      RegExp(
        r'(?:gender|sex)[:\-\s]*(male|female|transgender|m|f)\b',
        caseSensitive: false,
      ),
      RegExp(r'\b(male|female|transgender)\b', caseSensitive: false),
      RegExp(r'\b(M|F)\b'),
    ];

    for (final pattern in patterns) {
      final value = pattern.firstMatch(text)?.group(1)?.toLowerCase();
      final gender = switch (value) {
        'm' || 'male' => 'Male',
        'f' || 'female' => 'Female',
        'transgender' => 'Transgender',
        _ => null,
      };
      if (gender != null) return gender;
    }

    return null;
  }

  String? _extractMobile(String text) {
    final patterns = [
      RegExp(
        r'(?:mobile|mob|phone|contact|tel)[^\d+]*(?:\+91[-\s]?)?([6-9]\d{9})',
        caseSensitive: false,
      ),
      RegExp(r'\b(?:\+91[-\s]?)?([6-9]\d{9})\b'),
    ];

    for (final pattern in patterns) {
      final value = pattern.firstMatch(text)?.group(1);
      if (value != null) return value;
    }

    return null;
  }

  String? _extractPassportName(List<String> lines) {
    final surname = _valueAfterKeyword(
      lines,
      RegExp(r'\b(surname)\b', caseSensitive: false),
      maxLookAhead: 1,
    );
    final givenNames = _valueAfterKeyword(
      lines,
      RegExp(r'\b(given names?|name)\b', caseSensitive: false),
      maxLookAhead: 1,
    );
    final fullName = [
      givenNames,
      surname,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' ');

    if (_looksLikePersonName(fullName)) {
      return _titleCase(fullName);
    }

    return _extractGenericName(lines);
  }

  String? _extractGenericName(List<String> lines) {
    final labeled = _valueAfterKeyword(
      lines,
      RegExp(r'\b(name|full name|holder)\b', caseSensitive: false),
      maxLookAhead: 2,
    );
    if (_looksLikePersonName(labeled)) return _titleCase(labeled!);

    final scored = <_ScoredValue>[];
    for (var i = 0; i < lines.length && i < 12; i++) {
      final candidate = _stripCommonPrefixes(lines[i]);
      if (!_looksLikePersonName(candidate)) continue;
      if (_isBlockedNameLine(candidate) || _looksLikePanHeading(candidate)) {
        continue;
      }

      var score = 20;
      if (_isMostlyUppercaseWords(candidate)) score += 12;
      if (candidate.split(RegExp(r'\s+')).length >= 2) score += 10;
      score += (12 - i).clamp(0, 12);
      scored.add(_ScoredValue(_titleCase(candidate), score));
    }

    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.first.value;
  }

  String? _extractGenericAddress(List<String> lines) {
    return _extractAddressAfterKeyword(lines) ?? _extractAadhaarAddress(lines);
  }

  String? _extractKeywordValue(String text, List<String> labels) {
    for (final label in labels) {
      final match = RegExp(
        '$label[^A-Za-z0-9]*([A-Za-z][A-Za-z ]{2,30})',
        caseSensitive: false,
      ).firstMatch(text);
      final value = match?.group(1)?.trim();
      if (value != null && value.isNotEmpty) return _titleCase(value);
    }
    return null;
  }

  String? _extractDateAfter(String text, List<String> labels) {
    for (final label in labels) {
      final match = RegExp(
        '$label[^0-9]*(\\d{1,2}[/-]\\d{1,2}[/-]\\d{4}|\\d{4}-\\d{1,2}-\\d{1,2})',
        caseSensitive: false,
      ).firstMatch(text);
      final value = match?.group(1);
      if (value != null) return _toIsoDate(value);
    }
    return null;
  }

  String? _extractPanLabeledValue(List<String> lines, List<RegExp> labels) {
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!labels.any((label) => label.hasMatch(line))) continue;

      final sameLine = _cleanPossibleName(
        line.replaceFirst(
          RegExp(
            r".*\b(name|father'?s name|father name)\b[:\-\s]*",
            caseSensitive: false,
          ),
          '',
        ),
      );
      if (_looksLikePersonName(sameLine) && !_isBlockedNameLine(sameLine!)) {
        return sameLine;
      }

      for (var j = i + 1; j < lines.length && j <= i + 5; j++) {
        final candidate = _cleanPossibleName(lines[j]);
        if (_looksLikePersonName(candidate) &&
            !_isBlockedNameLine(candidate!) &&
            !_looksLikePanHeading(candidate)) {
          return candidate;
        }
      }
    }

    return null;
  }

  String? _valueAfterKeyword(
    List<String> lines,
    RegExp keyword, {
    int maxLookAhead = 1,
  }) {
    for (var i = 0; i < lines.length; i++) {
      if (!keyword.hasMatch(lines[i])) continue;

      final sameLine = _cleanPossibleName(
        lines[i]
            .replaceFirst(keyword, '')
            .replaceFirst(RegExp(r'^[:\-\s]+'), ''),
      );
      if (sameLine != null && sameLine.isNotEmpty) return sameLine;

      for (var j = i + 1; j < lines.length && j <= i + maxLookAhead; j++) {
        final candidate = _cleanPossibleName(lines[j]);
        if (candidate != null && candidate.isNotEmpty) return candidate;
      }
    }

    return null;
  }

  String _removeAddressPrefix(String value) {
    return value
        .replaceFirst(
          RegExp(
            r'.*\b(address|addr|residence|permanent address)\b[:\-\s]*',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
  }

  String? _finalizeAddress(List<String> lines) {
    final cleaned = lines
        .map(_cleanLine)
        .map(
          (e) => e
              .replaceAll(RegExp(r',+'), ',') // remove multiple commas
              .replaceAll(RegExp(r'\s+,'), ',') // remove space before comma
              .replaceAll(RegExp(r',\s*,'), ',') // fix double commas
              .trim(),
        )
        .where((line) => line.length > 2)
        .where((line) => !_isAadhaarFooterOrSlogan(line))
        .where((line) => _extractAadhaarNumber(line) == null)
        .toList();

    if (cleaned.isEmpty) return null;
    if (!cleaned.any(_looksLikeAddressLine)) return null;

    final address = cleaned
        .join(', ')
        .replaceAll(RegExp(r',+'), ',')
        .replaceAll(RegExp(r'\s+,'), ',')
        .replaceAll(RegExp(r',\s*,'), ',')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return address.length < 10 ? null : address;
  }

  bool _looksLikeAddressLine(String line) {
    final lower = line.toLowerCase();
    if (line.isEmpty || _isAadhaarFooterOrSlogan(line)) return false;
    if (_isBlockedNameLine(line) && !RegExp(r'\b\d{6}\b').hasMatch(line)) {
      return false;
    }
    if (RegExp(r'\b\d{6}\b').hasMatch(line)) return true;
    if (RegExp(r'\d').hasMatch(line) &&
        line.length >= 5 &&
        !_isAadhaarFooterOrSlogan(line)) {
      return true;
    }
    const addressWords = [
      'house',
      'flat',
      'road',
      'street',
      'lane',
      'near',
      'post',
      'po',
      'village',
      'dist',
      'district',
      'state',
      'nagar',
      'colony',
      'apartment',
      'sector',
      'ward',
      'taluk',
      'mandal',
      'layout',
      'block',
      'cross',
      'main',
      'pin',
    ];
    return addressWords.any(lower.contains);
  }

  bool _mayContinueAddress(String line) {
    if (_isAadhaarFooterOrSlogan(line)) return false;

    if (_isBlockedNameLine(line)) return false;

    if (_looksLikePersonName(line) && !RegExp(r'\d').hasMatch(line)) {
      return false;
    }

    final lower = line.toLowerCase();

    // Prevent QR/footer garbage
    if (lower.contains('authentication') ||
        lower.contains('qr code') ||
        lower.contains('uidai') ||
        lower.contains('government') ||
        lower.contains('download')) {
      return false;
    }

    return line.length >= 4;
  }

  bool _isAddressBoundary(String line) {
    final lower = line.toLowerCase();
    return lower.contains('government') ||
        lower.contains('unique identification') ||
        lower.contains('dob') ||
        lower.contains('date of birth') ||
        lower.contains('male') ||
        lower.contains('female') ||
        lower.contains('aadhaar') ||
        lower.contains('uidai') ||
        _isAadhaarFooterOrSlogan(line);
  }

  bool _isAadhaarFooterOrSlogan(String line) {
    final lower = line.toLowerCase();
    const blocked = [
      'should be updated',
      'updated in',
      'aadhaar is proof',
      'proof of identity',
      'proof of address',
      'not of citizenship',
      'verify identity',
      'vid',
      'uidai',
      'www.uidai',
      'help@uidai',
      '1947',
      'mera aadhaar',
      'government of india',
      'unique identification',
      'authority of india',
      'download date',
      'issue date',
    ];
    return blocked.any(lower.contains);
  }

  bool _looksLikePanHeading(String value) {
    final lower = value.toLowerCase();
    return lower.contains('income tax') ||
        lower.contains('permanent account') ||
        lower.contains('account number') ||
        lower.contains('govt') ||
        lower.contains('government') ||
        lower.contains('department');
  }

  bool _isMostlyUppercaseWords(String value) {
    final letters = value.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.length < 3) return false;
    final uppercase = RegExp(r'[A-Z]').allMatches(letters).length;
    return uppercase / letters.length >= 0.65;
  }

  int _firstIndexMatching(List<String> lines, List<RegExp> patterns) {
    for (var i = 0; i < lines.length; i++) {
      if (patterns.any((pattern) => pattern.hasMatch(lines[i]))) return i;
    }
    return -1;
  }

  String _stripCommonPrefixes(String value) {
    return value
        .replaceFirst(
          RegExp(r'^(name|full name)[:\-\s]+', caseSensitive: false),
          '',
        )
        .replaceFirst(RegExp(r'^(mr|mrs|ms)\.?\s+', caseSensitive: false), '')
        .trim();
  }

  String? _cleanPossibleName(String? value) {
    if (value == null) return null;

    final cleaned = value
        .replaceAll(
          RegExp(r"\b(dob|date of birth)\b", caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'[:\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return cleaned.isEmpty ? null : cleaned;
  }

  bool _nearKeyword(List<String> lines, int index, List<String> keywords) {
    final start = index - 2 < 0 ? 0 : index - 2;
    final end = index + 3 > lines.length ? lines.length : index + 3;
    final window = lines.sublist(start, end).join(' ').toLowerCase();
    return keywords.any(window.contains);
  }

  bool _looksLikePersonName(String? value) {
    if (value == null) return false;
    final trimmed = value.trim();
    if (trimmed.length < 3 || trimmed.length > 60) return false;
    if (RegExp(r'\d').hasMatch(trimmed)) return false;
    if (!RegExp(r"^[A-Za-z][A-Za-z .'-]+$").hasMatch(trimmed)) return false;
    if (trimmed.split(RegExp(r'\s+')).length > 5) return false;
    return true;
  }

  bool _isBlockedNameLine(String value) {
    final lower = value.toLowerCase();
    const blocked = [
      'government',
      'india',
      'unique identification',
      'authority',
      'aadhaar',
      'uidai',
      'income tax',
      'permanent account',
      'pan',
      'dob',
      'date of birth',
      'birth',
      'male',
      'female',
      'transgender',
      'son of',
      'daughter of',
      'wife of',
      'care of',

      'address',
      'mobile',
      'phone',
      'year of birth',
      'signature',
      'enrolment',
      'vid',
      'card',
      'qr',
      'authentication',
    ];

    return blocked.any(lower.contains);
  }

  String _titleCase(String value) {
    return value
        .trim()
        .split(RegExp(r'\s+'))
        .map((word) {
          if (word.isEmpty) return word;
          if (word.length == 1) return word.toUpperCase();
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String _toIsoDate(String value) {
    if (RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(value)) {
      final parts = value.split('-');
      return '${parts[0]}-${parts[1].padLeft(2, '0')}-'
          '${parts[2].padLeft(2, '0')}';
    }

    final parts = value.replaceAll('-', '/').split('/');
    if (parts.length != 3) return value;

    final day = parts[0].padLeft(2, '0');
    final month = parts[1].padLeft(2, '0');
    final year = parts[2];
    return '$year-$month-$day';
  }
}

class _CleanedOcr {
  const _CleanedOcr({required this.lines, required this.searchText});

  final List<String> lines;
  final String searchText;
}

class _ScoredValue {
  const _ScoredValue(this.value, this.score);

  final String value;
  final int score;
}
