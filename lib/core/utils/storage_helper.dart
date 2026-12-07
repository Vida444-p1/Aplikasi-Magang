import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'local_file_reader.dart';
import 'supabase_config.dart';

class UploadedFileInfo {
  final String fileName;
  final int fileSize;
  final String url;
  final Uint8List? bytes;

  UploadedFileInfo({
    required this.fileName,
    required this.fileSize,
    required this.url,
    this.bytes,
  });
}

class StorageHelper {
  static final SupabaseClient _client = SupabaseConfig.client;
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static final Map<String, Uint8List> _cachedBytes = {};

  static Uint8List? getCachedBytes(String urlOrPath) => _cachedBytes[urlOrPath.trim()];

  /// Memilih file dokumen PDF atau gambar dari perangkat pengguna
  static Future<UploadedFileInfo?> pickAndUploadDocument({
    String bucketName = 'documents',
    List<String> allowedExtensions = const ['pdf', 'doc', 'docx', 'png', 'jpg'],
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      final fileName = file.name;
      final fileBytes = file.bytes;
      final fileSize = file.size;

      if (fileBytes == null) return null;
      if (fileSize > maxFileSizeBytes) {
        throw Exception('Ukuran file melebihi batas maksimal 5 MB (${formatBytes(fileSize)}).');
      }

      final safeName = '${DateTime.now().millisecondsSinceEpoch}_${fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
      String publicUrl = '';

      try {
        // Upload ke Supabase Storage Bucket
        await _client.storage
            .from(bucketName)
            .uploadBinary(safeName, fileBytes, fileOptions: const FileOptions(upsert: true))
            .timeout(const Duration(seconds: 4));

        publicUrl = _client.storage.from(bucketName).getPublicUrl(safeName);
      } catch (e) {
        debugPrint('Supabase storage upload notice: $e. Menyimpan referensi berkas lokal.');
        publicUrl = kIsWeb ? 'local-doc://$safeName' : (file.path ?? 'local-doc://$safeName');
      }

      _cachedBytes[publicUrl] = fileBytes;

      return UploadedFileInfo(
        fileName: fileName,
        fileSize: fileSize,
        url: publicUrl,
        bytes: fileBytes,
      );
    } catch (e) {
      debugPrint('Error picking/uploading file: $e');
      rethrow;
    }
  }

  /// Membuka dokumen lokal (PDF) atau tautan URL langsung ke aplikasi tujuan
  static Future<bool> openDocumentOrUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;

    final cached = _cachedBytes[trimmed];
    if (cached != null && !trimmed.startsWith('http')) {
      await Printing.layoutPdf(onLayout: (_) async => cached);
      return true;
    }

    if (!kIsWeb && !trimmed.startsWith('http') && !trimmed.startsWith('local-doc://')) {
      final bytes = await readLocalFileBytes(trimmed);
      if (bytes != null) {
        if (trimmed.toLowerCase().endsWith('.pdf')) {
          await Printing.layoutPdf(onLayout: (_) async => bytes);
          return true;
        }
        final fileUri = Uri.file(trimmed);
        return await launchUrl(fileUri, mode: LaunchMode.externalApplication);
      }
    }

    final normalized = (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
        ? trimmed
        : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return false;

    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Format ukuran file dalam KB/MB
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
