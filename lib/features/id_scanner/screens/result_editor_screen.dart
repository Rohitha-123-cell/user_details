import 'package:flutter/material.dart';
import '../services/pdf_service.dart';

import '../../../core/utils/responsive.dart';
import '../models/id_card.dart';

class ResultEditorScreen extends StatefulWidget {
  const ResultEditorScreen({super.key, required this.card});

  final IdCard card;

  @override
  State<ResultEditorScreen> createState() => _ResultEditorScreenState();
}

class _ResultEditorScreenState extends State<ResultEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _idNumber;
  late final TextEditingController _dob;
  late final TextEditingController _fatherName;
  late final TextEditingController _gender;
  late final TextEditingController _mobile;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.card.name);
    _idNumber = TextEditingController(text: widget.card.idNumber);
    _dob = TextEditingController(text: widget.card.dob);
    _fatherName = TextEditingController(text: widget.card.fatherName);
    _gender = TextEditingController(text: widget.card.gender);
    _mobile = TextEditingController(text: widget.card.mobile);
    _address = TextEditingController(text: widget.card.address);
  }

  @override
  void dispose() {
    _name.dispose();
    _idNumber.dispose();
    _dob.dispose();
    _fatherName.dispose();
    _gender.dispose();
    _mobile.dispose();
    _address.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(
      widget.card.copyWith(
        name: _emptyToNull(_name.text),
        idNumber: _emptyToNull(_idNumber.text),
        dob: _emptyToNull(_dob.text),
        fatherName: _emptyToNull(_fatherName.text),
        gender: _emptyToNull(_gender.text),
        mobile: _emptyToNull(_mobile.text),
        address: _emptyToNull(_address.text),
      ),
    );
  }

  Future<void> _sharePdf() async {
    final updatedCard = widget.card.copyWith(
      name: _emptyToNull(_name.text),
      idNumber: _emptyToNull(_idNumber.text),
      dob: _emptyToNull(_dob.text),
      fatherName: _emptyToNull(_fatherName.text),
      gender: _emptyToNull(_gender.text),
      mobile: _emptyToNull(_mobile.text),
      address: _emptyToNull(_address.text),
    );

    await PdfService.shareIdCardPdf(updatedCard);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070A1A),
      appBar: AppBar(title: const Text('Edit extracted fields')),
      body: ListView(
        padding: EdgeInsets.all(Responsive.pagePadding(context)),
        children: [
          _Field(controller: _name, label: 'Full name'),
          _Field(controller: _idNumber, label: 'ID number'),
          _Field(controller: _dob, label: 'Date of birth'),
          _Field(controller: _fatherName, label: "Father's name"),
          _Field(controller: _gender, label: 'Gender'),
          _Field(controller: _mobile, label: 'Mobile'),
          _Field(controller: _address, label: 'Address', maxLines: 4),
          const SizedBox(height: 18),

          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Apply changes'),
          ),

          const SizedBox(height: 12),

          FilledButton.icon(
            onPressed: _sharePdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Share PDF'),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
