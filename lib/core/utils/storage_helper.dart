import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
            .timeout(const Duration(seconds: 6));

        publicUrl = _client.storage.from(bucketName).getPublicUrl(safeName);
      } catch (e) {
        if (!kDebugMode) {
          throw Exception('Gagal mengunggah berkas ke server penyimpanan. Pastikan koneksi stabil dan bucket "$bucketName" tersedia.');
        }
        debugPrint('Supabase storage upload notice: $e. Menggunakan URL data simulasi (Debug Mode).');
        publicUrl = 'https://storage.supabase.co/$bucketName/$safeName';
      }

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

  /// Format ukuran file dalam KB/MB
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
