import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path/path.dart';

class PDFViewerPage extends StatefulWidget {
  final File file;

  const PDFViewerPage({required this.file, super.key});

  @override
  State<PDFViewerPage> createState() => _PDFViewerPageState();
}

class _PDFViewerPageState extends State<PDFViewerPage> {
  final Completer<PDFViewController> _controller =
      Completer<PDFViewController>();

  PDFViewController? pdfController;
  int pages = 0;
  int indexPage = 0;
  bool isReady = false;
  String errorMessage = "";

  @override
  Widget build(BuildContext context) {
    final name = basename(widget.file.path);
    final text = '${indexPage + 1} / $pages';

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: pages >= 2
            ? [
                Center(child: Text(text, style: const TextStyle(fontSize: 16))),
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 30),
                  onPressed: () async {
                    if (pdfController == null) return;

                    final page = indexPage == 0 ? pages - 1 : indexPage - 1;
                    await pdfController!.setPage(page);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 30),
                  onPressed: () async {
                    if (pdfController == null) return;

                    final page = indexPage == pages - 1 ? 0 : indexPage + 1;
                    await pdfController!.setPage(page);
                  },
                ),
              ]
            : null,
      ),
      body: Stack(
        children: [
          PDFView(
            filePath: widget.file.path,
            enableSwipe: true,
            swipeHorizontal: true,
            autoSpacing: true,
            pageSnap: true,
            pageFling: true,
            onRender: (pageCount) {
              setState(() {
                pages = pageCount ?? 0;
                isReady = true;
              });
            },
            onViewCreated: (controller) {
              pdfController = controller;
              _controller.complete(controller);
            },
            onPageChanged: (page, _) {
              setState(() => indexPage = page ?? 0);
            },
            onError: (error) {
              setState(() => errorMessage = error.toString());
            },
            onPageError: (page, error) {
              setState(() => errorMessage = '$page: ${error.toString()}');
            },
          ),

          // Loading indicator
          if (!isReady) const Center(child: CircularProgressIndicator()),

          // Error display
          if (errorMessage.isNotEmpty)
            Center(
              child: Text(
                errorMessage,
                style: const TextStyle(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}
