// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:file_picker/file_picker.dart';

// class ImagePickerHelper {
//   static Future<File?> pickImage() async {
//     if (kIsWeb) {
//       // Web implementation
//       final result = await FilePicker.platform.pickFiles(
//         type: FileType.image,
//         allowMultiple: false,
//       );
//       return result != null ? File(result.files.single.path!) : null;
//     } else {
//       // Mobile implementation
//       final pickedFile = await ImagePicker().pickImage(
//         source: ImageSource.gallery,
//       );
//       return pickedFile != null ? File(pickedFile.path) : null;
//     }
//   }

//   static Future<List<File>> pickMultiImage() async {
//     if (kIsWeb) {
//       // Web implementation
//       final result = await FilePicker.platform.pickFiles(
//         type: FileType.image,
//         allowMultiple: true,
//       );
//       return result?.files.map((f) => File(f.path!)).toList() ?? [];
//     } else {
//       // Mobile implementation
//       final pickedFiles = await ImagePicker().pickMultiImage();
//       return pickedFiles?.map((f) => File(f.path)).toList() ?? [];
//     }
//   }
// }

// // Usage in your widget:
// Future<void> _pickImage(bool isLogo) async {
//   final image = await ImagePickerHelper.pickImage();
//   if (image != null) {
//     setState(() {
//       if (isLogo) {
//         _logoImage = image;
//       } else {
//         _coverImage = image;
//       }
//     });
//   }
// }

// Future<void> _pickGalleryImages() async {
//   final images = await ImagePickerHelper.pickMultiImage();
//   if (images.isNotEmpty) {
//     setState(() {
//       _galleryImages = images;
//     });
//   }
// }
