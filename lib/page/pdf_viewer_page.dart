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
  late final String fileName;
  final currentPage = ValueNotifier<int>(0);

  PDFViewController? pdfController;
  int pages = 0;
  bool isReady = false;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    fileName = basename(widget.file.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(fileName),
        actions: [
          ValueListenableBuilder(
            valueListenable: currentPage,
            builder: (_, value, __) {
              if (pages < 2) return const SizedBox.shrink();
              return Row(
                children: [
                  Text("${value + 1} / $pages"),
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () {
                      if (pdfController == null) return;
                      final page = value == 0 ? pages - 1 : value - 1;
                      pdfController!.setPage(page);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () {
                      if (pdfController == null) return;
                      final page = value == pages - 1 ? 0 : value + 1;
                      pdfController!.setPage(page);
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          PDFView(
            filePath: widget.file.path,
            enableSwipe: true,
            swipeHorizontal: true,
            autoSpacing: true,
            pageFling: true,
            onRender: (pageCount) {
              pages = pageCount ?? 0;
              setState(() => isReady = true);
            },
            onViewCreated: (controller) => pdfController = controller,
            onPageChanged: (page, _) => currentPage.value = page ?? 0,
            onError: (error) => setState(() => errorMessage = error.toString()),
            onPageError: (page, error) =>
                setState(() => errorMessage = '$page: $error'),
          ),

          if (!isReady)
            const Center(child: CircularProgressIndicator()),

          if (errorMessage.isNotEmpty)
            Center(child: Text(errorMessage, style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}
