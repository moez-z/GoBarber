import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ImageUploadService {
  static const _cloudName = 'dofmbjoqy'; // replace this
  static const _uploadPreset = 'nezf785h';

  /// Returns the image URL, or null if the user cancels.
  Future<String> upload(Uint8List bytes, String filename) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
    )
      ..fields['upload_preset'] = _uploadPreset
      ..files
          .add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final response = await http.Response.fromStream(
      await request.send().timeout(const Duration(seconds: 30)),
    );
    if (response.statusCode != 200) {
      throw Exception(
          'Upload failed (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['secure_url']
        as String;
  }
}
