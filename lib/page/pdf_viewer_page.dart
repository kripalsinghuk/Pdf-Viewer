import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path/path.dart';

class PDFViewerPage extends StatefulWidget {
  final File file;

  const PDFViewerPage({required this.file, super.key});

  @override
  State<PDFViewerPage> createState() => _PDFViewerPageState();
}

class _PDFViewerPageState extends State<PDFViewerPage>
    with SingleTickerProviderStateMixin {
  final Completer<PDFViewController> _controller =
      Completer<PDFViewController>();
  final GlobalKey _pdfKey = GlobalKey();

  PDFViewController? pdfController;
  int pages = 0;
  int indexPage = 0;
  bool isReady = false;
  String errorMessage = "";

  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _isAnimating = false;
  int _targetPage = 0;
  bool _isRightSwipe = true;
  ui.Image? _capturedImage;

  // Swipe gesture variables
  double _swipeProgress = 0.0;
  bool _isSwipeActive = false;
  double _swipeStartX = 0.0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );

    // Add listener to update UI during animation
    _animation.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _capturedImage?.dispose();
    super.dispose();
  }

  Future<ui.Image?> _captureWidget() async {
    try {
      // Wait a frame to ensure PDF is rendered
      await Future.delayed(const Duration(milliseconds: 50));

      final boundary =
          _pdfKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 2.0);
      return image;
    } catch (e) {
      debugPrint('Capture error: $e');
      return null;
    }
  }

  Future<void> _navigateToPage(int page, bool isRight) async {
    if (pdfController == null || _isAnimating || page == indexPage) return;
    if (page < 0 || page >= pages) return;

    // Capture current page BEFORE any state changes
    final capturedImage = await _captureWidget();

    if (capturedImage == null) {
      // Fallback: direct navigation without animation
      await pdfController!.setPage(page);
      setState(() => indexPage = page);
      return;
    }

    setState(() {
      _isAnimating = true;
      _targetPage = page;
      _isRightSwipe = isRight;
      _capturedImage = capturedImage;
    });

    // Start animation immediately
    await _animationController.forward(from: 0.0);

    // Change the actual page after animation
    if (mounted && pdfController != null) {
      await pdfController!.setPage(page);
      setState(() {
        indexPage = page;
        _isAnimating = false;
        _capturedImage?.dispose();
        _capturedImage = null;
      });
    }

    _animationController.reset();
  }

  void _onHorizontalDragStart(DragStartDetails details) async {
    if (_isAnimating || !isReady) return;

    // Capture the current page at the start of drag
    final capturedImage = await _captureWidget();
    if (capturedImage == null) return;

    setState(() {
      _isSwipeActive = true;
      _swipeStartX = details.localPosition.dx;
      _swipeProgress = 0.0;
      _capturedImage = capturedImage;
    });
  }

  void _onHorizontalDragUpdate(
    DragUpdateDetails details,
    BuildContext context,
  ) {
    if (!_isSwipeActive || _capturedImage == null) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final delta = details.localPosition.dx - _swipeStartX;
    final progress = (delta / screenWidth).clamp(-1.0, 1.0).abs();

    setState(() {
      _swipeProgress = progress;
      _isRightSwipe = delta > 0; // Swiping right
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) async {
    if (!_isSwipeActive) return;

    final shouldChangePage =
        _swipeProgress > 0.3; // Threshold to trigger page change

    if (shouldChangePage) {
      // Determine target page
      int targetPage;
      if (_isRightSwipe) {
        // Swipe right = go to previous page
        targetPage = indexPage == 0 ? pages - 1 : indexPage - 1;
      } else {
        // Swipe left = go to next page
        targetPage = indexPage == pages - 1 ? 0 : indexPage + 1;
      }

      setState(() {
        _isAnimating = true;
        _isSwipeActive = false;
        _targetPage = targetPage;
      });

      // Animate from current swipe progress to completion
      await _animationController.forward(from: _swipeProgress);

      // Change the actual page
      if (mounted && pdfController != null) {
        await pdfController!.setPage(targetPage);
        setState(() {
          indexPage = targetPage;
          _isAnimating = false;
          _swipeProgress = 0.0;
          _capturedImage?.dispose();
          _capturedImage = null;
        });
      }

      _animationController.reset();
    } else {
      // Snap back if threshold not met
      setState(() {
        _isSwipeActive = false;
        _swipeProgress = 0.0;
        _capturedImage?.dispose();
        _capturedImage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = basename(widget.file.path);
    final text = '${indexPage + 1} / $pages';

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: pages >= 2
            ? [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(text, style: const TextStyle(fontSize: 16)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 30),
                  onPressed: _isAnimating || _isSwipeActive
                      ? null
                      : () {
                          final page = indexPage == 0
                              ? pages - 1
                              : indexPage - 1;
                          _navigateToPage(page, false);
                        },
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 30),
                  onPressed: _isAnimating || _isSwipeActive
                      ? null
                      : () {
                          final page = indexPage == pages - 1
                              ? 0
                              : indexPage + 1;
                          _navigateToPage(page, true);
                        },
                ),
              ]
            : null,
      ),
      body:
       GestureDetector(
        onHorizontalDragStart: _onHorizontalDragStart,
        onHorizontalDragUpdate: (details) =>
            _onHorizontalDragUpdate(details, context),
        onHorizontalDragEnd: _onHorizontalDragEnd,
        child: Stack(
          children: [
            // Main PDF View
            RepaintBoundary(
              key: _pdfKey,
              child: AbsorbPointer(
                absorbing: _isSwipeActive || _isAnimating,
                child: PDFView(
                  filePath: widget.file.path,
                  enableSwipe: false, // We handle swipes manually now
                  swipeHorizontal: true,
                  autoSpacing: true,
                  pageSnap: true,
                  pageFling: false,
                  nightMode: false,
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
                    // Only update if not animating or swiping
                    if (!_isAnimating && !_isSwipeActive && page != null) {
                      setState(() => indexPage = page);
                    }
                  },
                  onError: (error) {
                    setState(() => errorMessage = error.toString());
                  },
                  onPageError: (page, error) {
                    setState(() => errorMessage = '$page: ${error.toString()}');
                  },
                ),
              ),
            ),

            // Page flip animation overlay (for both button and swipe gestures)
            if ((_isAnimating || _isSwipeActive) && _capturedImage != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: PageFlipPainter(
                      progress: _isSwipeActive
                          ? _swipeProgress
                          : _animation.value,
                      image: _capturedImage!,
                      isRightSwipe: _isRightSwipe,
                      backgroundColor: Theme.of(
                        context,
                      ).scaffoldBackgroundColor,
                    ),
                  ),
                ),
              ),

            // Loading indicator
            if (!isReady) const Center(child: CircularProgressIndicator()),

            // Error display
            if (errorMessage.isNotEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    errorMessage,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PageFlipPainter extends CustomPainter {
  final double progress;
  final ui.Image image;
  final Color? backgroundColor;
  final bool isRightSwipe;

  PageFlipPainter({
    required this.progress,
    required this.image,
    this.backgroundColor,
    required this.isRightSwipe,
  });

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (progress == 0.0) return;

    final paint = Paint()..filterQuality = FilterQuality.medium;
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    // Calculate curl parameters
    final curlWidth = size.width * 0.3; // Width of the curl effect
    final curlProgress = progress;

    if (isRightSwipe) {
      // Right swipe: page curls from left to right (revealing previous page)
      final curlX = size.width * curlProgress;

      // Draw background
      if (backgroundColor != null) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = backgroundColor!,
        );
      }

      // Draw shadow at the curl edge
      canvas.drawRect(
        Rect.fromLTWH(curlX - 5, 0, 15, size.height),
        shadowPaint,
      );

      // Draw the curling page
      for (double x = 0; x < size.width; x += 2.0) {
        if (x > curlX + curlWidth) {
          // Flat part of the page (not yet curled)
          final srcRect = Rect.fromLTWH(x, 0, 2, image.height.toDouble());
          final dstRect = Rect.fromLTWH(x, 0, 2, size.height);
          canvas.drawImageRect(image, srcRect, dstRect, paint);
        } else if (x > curlX && x <= curlX + curlWidth) {
          // Curling part
          final localX = (x - curlX) / curlWidth;
          final curve = math.cos(localX * math.pi / 2);
          final offset = curve * curlWidth * 0.3;

          final srcRect = Rect.fromLTWH(x, 0, 2, image.height.toDouble());
          final dstRect = Rect.fromLTWH(
            x + offset,
            offset * 0.2,
            2,
            size.height - offset * 0.4,
          );

          // Add slight transparency to curling area
          paint.color = Colors.white.withOpacity(1.0 - curve * 0.3);
          canvas.drawImageRect(image, srcRect, dstRect, paint);
          paint.color = Colors.white;
        }
      }
    } else {
      // Left swipe: page curls from right to left (revealing next page)
      final curlX = size.width * (1.0 - curlProgress);

      // Draw background
      if (backgroundColor != null) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = backgroundColor!,
        );
      }

      // Draw shadow at the curl edge
      canvas.drawRect(
        Rect.fromLTWH(curlX - 10, 0, 15, size.height),
        shadowPaint,
      );

      // Draw the curling page
      for (double x = 0; x < size.width; x += 2.0) {
        if (x < curlX - curlWidth) {
          // Flat part of the page (not yet curled)
          final srcRect = Rect.fromLTWH(x, 0, 2, image.height.toDouble());
          final dstRect = Rect.fromLTWH(x, 0, 2, size.height);
          canvas.drawImageRect(image, srcRect, dstRect, paint);
        } else if (x >= curlX - curlWidth && x < curlX) {
          // Curling part
          final localX = (x - (curlX - curlWidth)) / curlWidth;
          final curve = math.sin(localX * math.pi / 2);
          final offset = curve * curlWidth * 0.3;

          final srcRect = Rect.fromLTWH(x, 0, 2, image.height.toDouble());
          final dstRect = Rect.fromLTWH(
            x - offset,
            offset * 0.2,
            2,
            size.height - offset * 0.4,
          );

          // Add slight transparency to curling area
          paint.color = Colors.white.withOpacity(1.0 - curve * 0.3);
          canvas.drawImageRect(image, srcRect, dstRect, paint);
          paint.color = Colors.white;
        }
      }
    }
  }

  @override
  bool shouldRepaint(PageFlipPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.image != image;
  }
}
