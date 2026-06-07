import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/providers/auth_providers.dart';
import '../models/id_card.dart';
import '../providers/id_card_providers.dart';
import '../widgets/id_card_result_card.dart';

class IdScannerScreen extends ConsumerStatefulWidget {
  const IdScannerScreen({super.key});

  @override
  ConsumerState<IdScannerScreen> createState() => _IdScannerScreenState();
}

class _IdScannerScreenState extends ConsumerState<IdScannerScreen> {
  DocumentType _documentType = DocumentType.aadhaar;

  Future<void> _scan(ImageSource source) async {
    await ref
        .read(idScannerControllerProvider.notifier)
        .scan(source: source, documentType: _documentType);

    if (!mounted) return;
    final state = ref.read(idScannerControllerProvider);
    state.whenOrNull(
      error: (error, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString()))),
    );
  }

  Future<void> _save() async {
    await ref.read(idScannerControllerProvider.notifier).saveCurrent();

    if (!mounted) return;
    final state = ref.read(idScannerControllerProvider);
    state.whenOrNull(
      data: (card) {
        if (card?.id != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Saved to Supabase')));
        }
      },
      error: (error, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString()))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scannerState = ref.watch(idScannerControllerProvider);
    final isLoading = scannerState.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ID OCR Scanner'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _UploadPanel(
              documentType: _documentType,
              isLoading: isLoading,
              onDocumentChanged: (value) =>
                  setState(() => _documentType = value),
              onCamera: () => _scan(ImageSource.camera),
              onGallery: () => _scan(ImageSource.gallery),
            ),
            const SizedBox(height: 16),
            scannerState.when(
              data: (card) {
                if (card == null) return const _EmptyResult();
                return IdCardResultCard(
                  card: card,
                  onSave: card.id == null ? _save : null,
                  onClear: () =>
                      ref.read(idScannerControllerProvider.notifier).clear(),
                );
              },
              loading: () => const _ScanningCard(),
              error: (error, _) => _ErrorCard(message: error.toString()),
            ),
          ],
        ),
      ),
    );
  }
}

class _UploadPanel extends StatelessWidget {
  const _UploadPanel({
    required this.documentType,
    required this.isLoading,
    required this.onDocumentChanged,
    required this.onCamera,
    required this.onGallery,
  });

  final DocumentType documentType;
  final bool isLoading;
  final ValueChanged<DocumentType> onDocumentChanged;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload document',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose the card type, then capture or select an image.',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 18),
            SegmentedButton<DocumentType>(
              segments: const [
                ButtonSegment(
                  value: DocumentType.aadhaar,
                  label: Text('Aadhaar'),
                  icon: Icon(Icons.badge_outlined),
                ),
                ButtonSegment(
                  value: DocumentType.pan,
                  label: Text('PAN'),
                  icon: Icon(Icons.credit_card),
                ),
              ],
              selected: {documentType},
              onSelectionChanged: isLoading
                  ? null
                  : (values) => onDocumentChanged(values.first),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isLoading ? null : onCamera,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : onGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResult extends StatelessWidget {
  const _EmptyResult();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: const Column(
        children: [
          Icon(Icons.document_scanner_outlined, size: 42),
          SizedBox(height: 12),
          Text(
            'Scanned details will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _ScanningCard extends StatelessWidget {
  const _ScanningCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Reading text from the image...')),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Text(message, style: const TextStyle(color: Color(0xFF991B1B))),
    );
  }
}
