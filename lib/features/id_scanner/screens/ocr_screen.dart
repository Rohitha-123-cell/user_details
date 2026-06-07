import 'dart:ui';
import '../services/pdf_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/responsive.dart';
import '../models/id_card.dart';
import '../providers/id_card_providers.dart';
import 'live_camera_screen.dart';
import 'result_editor_screen.dart';

class OcrScreen extends ConsumerStatefulWidget {
  const OcrScreen({super.key});

  @override
  ConsumerState<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends ConsumerState<OcrScreen> {
  DocumentType _documentType = DocumentType.aadhaar;

  Future<void> _scan(ImageSource source) async {
    await ref
        .read(idScannerControllerProvider.notifier)
        .scan(source: source, documentType: _documentType);
    _showMessage('Scanned successfully');

    if (!mounted) return;
    ref
        .read(idScannerControllerProvider)
        .whenOrNull(error: (error, _) => _showMessage(error.toString()));
  }

  Future<void> _openLiveCamera() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveCameraScreen(documentType: _documentType),
      ),
    );
  }

  Future<void> _edit(IdCard card) async {
    final updated = await Navigator.of(context).push<IdCard>(
      MaterialPageRoute(builder: (_) => ResultEditorScreen(card: card)),
    );
    if (updated != null) {
      ref.read(idScannerControllerProvider.notifier).updateCurrent(updated);
    }
  }

  Future<void> _save() async {
    await ref.read(idScannerControllerProvider.notifier).saveCurrent();

    if (!mounted) return;
    ref
        .read(idScannerControllerProvider)
        .whenOrNull(
          data: (card) {
            if (card?.id != null) {
              _showMessage('Saved to Supabase');
            }
          },
          error: (error, _) => _showMessage(error.toString()),
        );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF111827),
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scannerState = ref.watch(idScannerControllerProvider);
    final isLoading = scannerState.isLoading;

    return Scaffold(                    // ← ADD THIS
      backgroundColor: const Color(0xFF070A1A),
      appBar: AppBar(
        title: const Text('OCR Workspace'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body:LayoutBuilder(
      builder: (context, constraints) {
        final media = MediaQuery.sizeOf(context);
        final isWide = constraints.maxWidth >= 980 && media.width >= 980;

        final content = [
          _ScannerCommandPanel(
            documentType: _documentType,
            isLoading: isLoading,
            onDocumentChanged: (value) {
              setState(() => _documentType = value);
              final currentState = ref.read(idScannerControllerProvider);
              currentState.whenOrNull(
                data: (card) {
                  if (card != null && card.id == null) {
                    ref.read(idScannerControllerProvider.notifier).clear();
                  }
                },
              );
            },
            onLiveCamera: _openLiveCamera,
            onCamera: () => _scan(ImageSource.camera),
            onGallery: () => _scan(ImageSource.gallery),
          ),
          scannerState.when(
            data: (card) {
              if (card == null) {
                return _PremiumEmptyState(onTap: _openLiveCamera);
              }
              return _ResultPanel(
                card: card,
                onEdit: () => _edit(card),
                onSave: card.id == null ? _save : null,
                onClear: () =>
                    ref.read(idScannerControllerProvider.notifier).clear(),
              );
            },
            loading: () => const _ScanningPanel(),
            error: (error, _) => _ErrorPanel(message: error.toString()),
          ),
        ];
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 9, child: content[0]),
              const SizedBox(width: 24),
              Expanded(flex: 11, child: content[1]),
            ],
          );
        }

        return ListView(
          padding: EdgeInsets.only(bottom: Responsive.pagePadding(context)),
          children: [
            content[0],
            SizedBox(height: Responsive.pagePadding(context)),
            content[1],
          ],
        );
      },
    ));
  }
}

// ================== ALL WIDGETS BELOW ==================

class _ScannerCommandPanel extends StatelessWidget {
  const _ScannerCommandPanel({
    required this.documentType,
    required this.isLoading,
    required this.onDocumentChanged,
    required this.onLiveCamera,
    required this.onCamera,
    required this.onGallery,
  });

  final DocumentType documentType;
  final bool isLoading;
  final ValueChanged<DocumentType> onDocumentChanged;
  final VoidCallback onLiveCamera;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    final titleSize = Responsive.titleSize(context);

    return _GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Eyebrow(text: 'OCR workspace'),
          const SizedBox(height: 14),
          Text(
            'Scan identity cards with secure ML-powered extraction.',
            style: TextStyle(
              color: Colors.white,
              fontSize: titleSize,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Capture an Aadhaar or PAN image, extract key details, and save the result to Supabase.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              height: 1.5,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _DocumentTypeChip(
                label: 'Aadhaar',
                icon: Icons.badge_outlined,
                isSelected: documentType == DocumentType.aadhaar,
                onTap: () => onDocumentChanged(DocumentType.aadhaar),
              ),
              _DocumentTypeChip(
                label: 'PAN',
                icon: Icons.credit_card,
                isSelected: documentType == DocumentType.pan,
                onTap: () => onDocumentChanged(DocumentType.pan),
              ),
              _DocumentTypeChip(
                label: 'Passport',
                icon: Icons.public,
                isSelected: documentType == DocumentType.passport,
                onTap: () => onDocumentChanged(DocumentType.passport),
              ),
              _DocumentTypeChip(
                label: 'DL',
                icon: Icons.drive_eta_outlined,
                isSelected: documentType == DocumentType.drivingLicense,
                onTap: () => onDocumentChanged(DocumentType.drivingLicense),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _GlassActionButton(
            icon: Icons.photo_camera_outlined,
            label: 'Quick camera capture',
            onPressed: isLoading ? null : onCamera,
          ),
          const SizedBox(height: 14),
          _GlassActionButton(
            icon: Icons.photo_library_outlined,
            label: 'Choose from gallery',
            onPressed: isLoading ? null : onGallery,
          ),
        ],
      ),
    );
  }
}

// ================== RESULT PANEL (Clean Version) ==================

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.card,
    required this.onEdit,
    required this.onSave,
    required this.onClear,
  });

  final IdCard card;
  final VoidCallback onEdit;
  final VoidCallback? onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final saved = card.id != null;

    return _GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (saved) const _SuccessBanner(),
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
                  ),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getDocumentTitle(card.documentType),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      saved ? 'Saved securely' : 'Review before saving',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          _FieldTile(label: 'Name', value: card.name),
          _FieldTile(
            label: _getIdNumberLabel(card.documentType),
            value: card.idNumber,
          ),
          _FieldTile(label: 'Date of Birth', value: card.dob),

          if (card.documentType == DocumentType.aadhaar) ...[
            if (card.fatherName != null)
              _FieldTile(label: "Father's Name", value: card.fatherName),
            if (card.gender != null)
              _FieldTile(label: 'Gender', value: card.gender),
            if (card.mobile != null)
              _FieldTile(label: 'Mobile', value: card.mobile),
            if (card.address != null)
              _FieldTile(label: 'Address', value: card.address),
          ],

          if (card.documentType == DocumentType.pan && card.fatherName != null)
            _FieldTile(label: "Father's Name", value: card.fatherName),

          const SizedBox(height: 8),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Raw OCR text',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              children: [
                SelectableText(
                  card.rawText.isEmpty ? 'No text detected.' : card.rawText,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              SizedBox(
                width: 180,
                child: _GradientActionButton(
                  icon: saved
                      ? Icons.check_circle_outline
                      : Icons.cloud_upload_outlined,
                  label: saved ? 'Saved' : 'Save result',
                  onPressed: onSave,
                ),
              ),
              _IconGlassButton(
                tooltip: 'Edit',
                icon: Icons.edit_outlined,
                onPressed: onEdit,
              ),
              _IconGlassButton(
                tooltip: 'Share as PDF',
                icon: Icons.picture_as_pdf,
                onPressed: () async => await PdfService.shareIdCardPdf(card),
              ),
              _IconGlassButton(
                tooltip: 'Clear',
                icon: Icons.close,
                onPressed: onClear,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getDocumentTitle(DocumentType type) {
    return switch (type) {
      DocumentType.aadhaar => 'AADHAAR CARD DETAILS',
      DocumentType.pan => 'PAN CARD DETAILS',
      DocumentType.passport => 'PASSPORT DETAILS',
      DocumentType.drivingLicense => 'DRIVING LICENSE DETAILS',
      _ => 'ID CARD DETAILS',
    };
  }

  String _getIdNumberLabel(DocumentType type) {
    return switch (type) {
      DocumentType.aadhaar => 'Aadhaar Number',
      DocumentType.pan => 'PAN Number',
      DocumentType.passport => 'Passport Number',
      DocumentType.drivingLicense => 'DL Number',
      _ => 'ID Number',
    };
  }
}

class _PremiumEmptyState extends StatelessWidget {
  const _PremiumEmptyState({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8B5CF6), Color(0xFF2563EB)],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x772563EB), blurRadius: 34),
                  ],
                ),
                child: const Icon(
                  Icons.document_scanner_outlined,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Ready to scan',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                'Your extracted name, ID number, date of birth, and raw OCR text will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.66),
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanningPanel extends StatelessWidget {
  const _ScanningPanel();

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 58,
              height: 58,
              child: CircularProgressIndicator(
                color: Color(0xFF67E8F9),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Reading document',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Extracting structured fields from the image.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFFCA5A5), size: 52),
            const SizedBox(height: 14),
            const Text(
              'Something went wrong',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.68)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF22C55E).withValues(alpha: 0.22),
            const Color(0xFF06B6D4).withValues(alpha: 0.16),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF86EFAC).withValues(alpha: 0.3),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline, color: Color(0xFF86EFAC)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Saved successfully to your Supabase workspace.',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTile extends StatelessWidget {
  const _FieldTile({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value == null || value!.isEmpty ? 'Not found' : value!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = Responsive.cardRadius(context);
    final padding = Responsive.panelPadding(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 40,
                offset: Offset(0, 22),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0xFF67E8F9).withValues(alpha: 0.12),
        border: Border.all(
          color: const Color(0xFF67E8F9).withValues(alpha: 0.24),
        ),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF67E8F9),
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _GradientActionButton extends StatelessWidget {
  const _GradientActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: onPressed == null
            ? null
            : const LinearGradient(
                colors: [
                  Color(0xFF8B5CF6),
                  Color(0xFF2563EB),
                  Color(0xFF06B6D4),
                ],
              ),
        boxShadow: onPressed == null
            ? null
            : const [
                BoxShadow(
                  color: Color(0x772563EB),
                  blurRadius: 24,
                  offset: Offset(0, 14),
                ),
              ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.08),
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(58),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  const _GlassActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(58),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.white.withValues(alpha: 0.07),
      ),
    );
  }
}

class _IconGlassButton extends StatelessWidget {
  const _IconGlassButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
        color: Colors.white,
        style: IconButton.styleFrom(
          fixedSize: const Size(58, 58),
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}

class _DocumentTypeChip extends StatelessWidget {
  const _DocumentTypeChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF06B6D4)],
                )
              : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
