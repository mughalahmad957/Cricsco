import 'dart:typed_data';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class StorageService {
  /// Converts image file to base64 string for storage in Firestore
  /// Returns base64 encoded string that can be stored directly in Firestore
  Future<String> convertImageToBase64(XFile imageFile) async {
    try {
      // Read file bytes
      final Uint8List imageBytes = await imageFile.readAsBytes();
      
      // Convert to base64 string
      final String base64String = base64Encode(imageBytes);
      
      return base64String;
    } catch (e) {
      rethrow;
    }
  }

  /// Converts base64 string back to Uint8List for display
  Uint8List? base64ToUint8List(String? base64String) {
    if (base64String == null || base64String.isEmpty) {
      return null;
    }
    
    try {
      return base64Decode(base64String);
    } catch (e) {
      return null;
    }
  }
}


