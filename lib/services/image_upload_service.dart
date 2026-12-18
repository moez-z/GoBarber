import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ImageUploadService {
  static const _cloudName = 'Ydofmbjoqy';
  static const _uploadPreset = 'nezf785h';

  final _picker = ImagePicker();

  /// Lets the user pick an image from the gallery.
  Future<XFile?> pickImage() {
    return _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,   // resize before upload to save bandwidth
      imageQuality: 80,
    );
  }

  /// Uploads to Cloudinary and returns the public image URL.
  Future<String> upload(XFile file) async {
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      throw HttpException('Upload failed: $body');
    }
    return jsonDecode(body)['secure_url'] as String;
  }
}