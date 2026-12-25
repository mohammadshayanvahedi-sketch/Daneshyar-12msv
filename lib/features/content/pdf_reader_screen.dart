import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../app/theme/app_colors.dart';

class PdfReaderScreen extends StatelessWidget {
  const PdfReaderScreen({
    super.key,
    required this.path,
    required this.title,
  });

  final String path;
  final String title;

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(title.isEmpty ? 'مطالعه PDF' : title),
        backgroundColor: AppColors.panel,
      ),
      body: file.existsSync()
          ? PdfViewer.file(path)
          : const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'فایل PDF در حافظه این دستگاه پیدا نشد. ممکن است فایل اصلی جابه‌جا شده باشد.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}
