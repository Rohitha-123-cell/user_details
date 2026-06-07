import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/supabase_provider.dart';
import '../models/id_card.dart';
import '../repositories/id_card_repository.dart';
import '../services/ocr_service.dart';

final imagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

final ocrServiceProvider = Provider<OcrService>((ref) {
  final service = OcrService();
  ref.onDispose(service.dispose);
  return service;
});

final idCardRepositoryProvider = Provider<IdCardRepository>((ref) {
  return IdCardRepository(ref.watch(supabaseClientProvider));
});

final idCardHistoryProvider = FutureProvider.autoDispose<List<IdCard>>((ref) {
  return ref.watch(idCardRepositoryProvider).fetchMine();
});

final idScannerControllerProvider =
    StateNotifierProvider<IdScannerController, AsyncValue<IdCard?>>((ref) {
      return IdScannerController(
        picker: ref.watch(imagePickerProvider),
        ocrService: ref.watch(ocrServiceProvider),
        repository: ref.watch(idCardRepositoryProvider),
      );
    });

class IdScannerController extends StateNotifier<AsyncValue<IdCard?>> {
  IdScannerController({
    required ImagePicker picker,
    required OcrService ocrService,
    required IdCardRepository repository,
  }) : _picker = picker,
       _ocrService = ocrService,
       _repository = repository,
       super(const AsyncData(null));

  final ImagePicker _picker;
  final OcrService _ocrService;
  final IdCardRepository _repository;

  Future<void> scan({
    required ImageSource source,
    required DocumentType documentType,
  }) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 92,
      maxWidth: 1800,
    );

    if (pickedFile == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ocrService.scanImage(pickedFile.path, documentType),
    );
  }

  Future<void> scanImagePath({
    required String imagePath,
    DocumentType documentType = DocumentType.unknown,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _ocrService.scanImage(imagePath, documentType),
    );
  }

  void updateCurrent(IdCard card) => state = AsyncData(card);

  Future<void> saveCurrent() async {
    final current = switch (state) {
      AsyncData(:final value) => value,
      _ => null,
    };
    if (current == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.save(current));
  }

  void clear() => state = const AsyncData(null);
}
