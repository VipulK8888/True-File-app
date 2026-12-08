import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class PDFViewerScreen extends StatefulWidget {
  final String pdfUrl;
  final String fileName;
  final String? localFilePath;

  const PDFViewerScreen({
    super.key,
    this.pdfUrl = '',
    required this.fileName,
    this.localFilePath,
  });

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen> {
  String? localPath;

  @override
  void initState() {
    super.initState();
    if (widget.localFilePath != null && widget.localFilePath!.isNotEmpty) {
      localPath = widget.localFilePath;
    } else {
      downloadPDF();
    }
  }

  Future downloadPDF() async {

    var response =
    await http.get(Uri.parse(widget.pdfUrl));

    var dir =
    await getApplicationDocumentsDirectory();

    File file =
    File("${dir.path}/${widget.fileName}");

    await file.writeAsBytes(response.bodyBytes);

    setState(() {
      localPath = file.path;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("View PDF"),
      ),

      body: localPath == null
          ? const Center(
          child: CircularProgressIndicator())
          : PDFView(filePath: localPath!),
    );
  }
}
