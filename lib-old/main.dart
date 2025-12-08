// import 'dart:io';
// import 'dart:math' as math;
// import 'dart:ui' as ui;
// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:pdfx/pdfx.dart';

// void main() {
//   runApp(const PdfFlipApp());
// }

// class PdfFlipApp extends StatelessWidget {
//   const PdfFlipApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'PDF Page Flip Viewer',
//       theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
//       home: const FilePickerScreen(),
//     );
//   }
// }

// // --- 1. File Picker Screen ---
// class FilePickerScreen extends StatefulWidget {
//   const FilePickerScreen({super.key});

//   @override
//   State<FilePickerScreen> createState() => _FilePickerScreenState();
// }

// class _FilePickerScreenState extends State<FilePickerScreen> {
//   bool _isLoading = false;

//   Future<void> _pickPdfFile() async {
//     setState(() {
//       _isLoading = true;
//     });

//     try {
//       FilePickerResult? result = await FilePicker.platform.pickFiles(
//         type: FileType.custom,
//         allowedExtensions: ['pdf'],
//       );

//       if (result != null && result.files.single.path != null) {
//         if (mounted) {
//           Navigator.of(context).push(
//             MaterialPageRoute(
//               builder: (context) =>
//                   PdfViewerWithFlip(pdfPath: result.files.single.path!),
//             ),
//           );
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('PDF Page Flip Demo'),
//         backgroundColor: Theme.of(context).colorScheme.inversePrimary,
//       ),
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: <Widget>[
//             const Text(
//               'Tap the button to select a PDF file from your device.',
//               textAlign: TextAlign.center,
//               style: TextStyle(fontSize: 16),
//             ),
//             const SizedBox(height: 30),
//             ElevatedButton.icon(
//               onPressed: _isLoading ? null : _pickPdfFile,
//               icon: _isLoading
//                   ? const SizedBox(
//                       width: 20,
//                       height: 20,
//                       child: CircularProgressIndicator(strokeWidth: 2),
//                     )
//                   : const Icon(Icons.picture_as_pdf),
//               label: Text(_isLoading ? 'Loading...' : 'Select PDF'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // --- 2. PDF Viewer with Page Flip ---
// class PdfViewerWithFlip extends StatefulWidget {
//   final String pdfPath;
//   const PdfViewerWithFlip({required this.pdfPath, super.key});

//   @override
//   State<PdfViewerWithFlip> createState() => _PdfViewerWithFlipState();
// }

// class _PdfViewerWithFlipState extends State<PdfViewerWithFlip>
//     with SingleTickerProviderStateMixin {
//   late PdfDocument _pdfDocument;
//   bool _isDocumentLoaded = false;
//   int _currentPage = 0;
//   late AnimationController _flipController;
//   late Animation<double> _flipAnimation;
//   bool _isFlipping = false;
//   int _targetPage = 0;
//   bool _isRightSwipe = false;

//   final Map<int, PdfPageImage> _pageCache = {};
//   final Map<int, ui.Image> _uiImageCache = {};
//   bool _isPreloading = false;
//   int cacheWindow = 10; // Keep +/- 10 pages

//   @override
//   void initState() {
//     super.initState();
//     _flipController = AnimationController(
//       duration: const Duration(milliseconds: 800),
//       vsync: this,
//     );
//     _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
//     );
//     _loadPdfDocument();
//   }

//   @override
//   void dispose() {
//     _flipController.dispose();
//     _pdfDocument.close();
//     super.dispose();
//   }

//   Future<void> _loadPdfDocument() async {
//     try {
//       _pdfDocument = await PdfDocument.openFile(widget.pdfPath);
//       setState(() {
//         _isDocumentLoaded = true;
//       });
//       _preloadPages();
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('Error loading PDF: $e')));
//       }
//     }
//   }

//   Future<void> _preloadPages() async {
//     if (_isPreloading) return;
//     _isPreloading = true;

//     final pagesToLoad = <int>{
//       _currentPage,
//       if (_currentPage > 0) _currentPage - 1,
//       if (_currentPage < _pdfDocument.pagesCount - 1) _currentPage + 1,
//       if (_currentPage < _pdfDocument.pagesCount - 2) _currentPage + 2,
//     };

//     for (final pageIndex in pagesToLoad) {
//       if (!_pageCache.containsKey(pageIndex)) {
//         try {
//           final pageImage = await _renderPage(pageIndex + 1);
//           _pageCache[pageIndex] = pageImage;

//           // Convert to ui.Image for the flip effect
//           final uiImage = await _convertToUiImage(pageImage);
//           _uiImageCache[pageIndex] = uiImage;
//         } catch (e) {
//           // Silently fail preloading
//         }
//       }
//     }

//     _isPreloading = false;
//   }

//   Future<PdfPageImage> _renderPage(int pageNumber) async {
//     final page = await _pdfDocument.getPage(pageNumber);
//     final pageImage = await page.render(
//       width: (MediaQuery.of(context).size.width * 2.5),
//       height: (MediaQuery.of(context).size.height * 2.5),
//     );
//     await page.close();
//     return pageImage!;
//   }

//   Future<ui.Image> _convertToUiImage(PdfPageImage pageImage) async {
//     final codec = await ui.instantiateImageCodec(pageImage.bytes);
//     final frame = await codec.getNextFrame();
//     return frame.image;
//   }

//   PdfPageImage? _getCachedPage(int pageIndex) {
//     return _pageCache[pageIndex];
//   }

//   ui.Image? _getCachedUiImage(int pageIndex) {
//     return _uiImageCache[pageIndex];
//   }

//   void _flipToPage(int page) async {
//     if (_isFlipping ||
//         page < 0 ||
//         page >= _pdfDocument.pagesCount ||
//         page == _currentPage) {
//       return;
//     }

//     // Determine swipe direction
//     final isRightSwipe = page < _currentPage;

//     // Ensure target page is loaded
//     if (!_uiImageCache.containsKey(page)) {
//       try {
//         final pageImage = await _renderPage(page + 1);
//         _pageCache[page] = pageImage;
//         final uiImage = await _convertToUiImage(pageImage);
//         _uiImageCache[page] = uiImage;
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(
//             context,
//           ).showSnackBar(const SnackBar(content: Text('Error loading page')));
//         }
//         return;
//       }
//     }

//     setState(() {
//       _isFlipping = true;
//       _targetPage = page;
//       _isRightSwipe = isRightSwipe;
//     });

//     _flipController.forward(from: 0).then((_) {
//       setState(() {
//         _currentPage = _targetPage;
//         _isFlipping = false;
//       });
//       _flipController.reset();
//       _preloadPages();
//       _cleanupCache();
//     });
//   }


//   void _cleanupCache() {
//     final keysToRemove = _pageCache.keys.where((key) {
//       return (key - _currentPage).abs() > cacheWindow;
//     }).toList();

//     for (final key in keysToRemove) {
//       _pageCache.remove(key);
//       _uiImageCache[key]?.dispose();
//       _uiImageCache.remove(key);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (!_isDocumentLoaded) {
//       return Scaffold(
//         appBar: AppBar(
//           title: const Text('Loading PDF...'),
//           backgroundColor: Theme.of(context).colorScheme.inversePrimary,
//         ),
//         body: const Center(child: CircularProgressIndicator()),
//       );
//     }

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Page Flip PDF Viewer'),
//         backgroundColor: Theme.of(context).colorScheme.inversePrimary,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.skip_previous),
//             onPressed: () => _flipToPage(_currentPage - 1),
//           ),
//           IconButton(
//             icon: const Icon(Icons.skip_next),
//             onPressed: () => _flipToPage(_currentPage + 1),
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             child: PageFlipViewer(
//               currentPage: _currentPage,
//               targetPage: _targetPage,
//               isFlipping: _isFlipping,
//               flipAnimation: _flipAnimation,
//               doc: _pdfDocument,
//               getCachedPage: _getCachedPage,
//               getCachedUiImage: _getCachedUiImage,
//               renderPage: _renderPage,
//               convertToUiImage: _convertToUiImage,
//               onFlipRequested: _flipToPage,
//               isRightSwipe: _isRightSwipe,
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.all(16),
//             child: Text(
//               'Page ${_currentPage + 1} of ${_pdfDocument.pagesCount}',
//               style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // --- 3. Page Flip Viewer ---
// class PageFlipViewer extends StatefulWidget {
//   final int currentPage;
//   final int targetPage;
//   final bool isFlipping;
//   final Animation<double> flipAnimation;
//   final PdfDocument doc;
//   final PdfPageImage? Function(int) getCachedPage;
//   final ui.Image? Function(int) getCachedUiImage;
//   final Future<PdfPageImage> Function(int) renderPage;
//   final Future<ui.Image> Function(PdfPageImage) convertToUiImage;
//   final Function(int) onFlipRequested;
//   final bool isRightSwipe;

//   const PageFlipViewer({
//     required this.currentPage,
//     required this.targetPage,
//     required this.isFlipping,
//     required this.flipAnimation,
//     required this.doc,
//     required this.getCachedPage,
//     required this.getCachedUiImage,
//     required this.renderPage,
//     required this.convertToUiImage,
//     required this.onFlipRequested,
//     required this.isRightSwipe,
//     super.key,
//   });

//   @override
//   State<PageFlipViewer> createState() => _PageFlipViewerState();
// }

// class _PageFlipViewerState extends State<PageFlipViewer> {
//   double _dragStartX = 0;
//   double _dragUpdateX = 0;
//   bool _isDragging = false;
//   bool _isZoomed = false;

//   void _onZoomChanged(bool isZoomed) {
//     setState(() {
//       _isZoomed = isZoomed;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onHorizontalDragStart: _isZoomed || widget.isFlipping
//           ? null
//           : (details) {
//               _dragStartX = details.globalPosition.dx;
//               _dragUpdateX = 0;
//               setState(() {
//                 _isDragging = true;
//               });
//             },
//       onHorizontalDragUpdate: _isZoomed || widget.isFlipping
//           ? null
//           : (details) {
//               setState(() {
//                 _dragUpdateX = details.globalPosition.dx - _dragStartX;
//               });
//             },
//       onHorizontalDragEnd: _isZoomed || widget.isFlipping
//           ? null
//           : (details) {
//               setState(() {
//                 _isDragging = false;
//               });

//               final velocity = details.primaryVelocity ?? 0;
//               final threshold = MediaQuery.of(context).size.width * 0.3;

//               if (_dragUpdateX > threshold || velocity > 500) {
//                 widget.onFlipRequested(widget.currentPage - 1);
//               } else if (_dragUpdateX < -threshold || velocity < -500) {
//                 widget.onFlipRequested(widget.currentPage + 1);
//               }

//               _dragUpdateX = 0;
//             },
//       child: Container(
//         color: Colors.grey.shade300,
//         child: widget.isFlipping ? _buildFlipAnimation() : _buildStaticPage(),
//       ),
//     );
//   }

//   Widget _buildFlipAnimation() {
//     final currentImage = widget.getCachedUiImage(widget.currentPage);
//     final targetImage = widget.getCachedUiImage(widget.targetPage);

//     if (currentImage == null || targetImage == null) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     return Stack(
//       children: [
//         // Target page (underneath)
//         Positioned.fill(
//           child: Container(
//             color: Colors.white,
//             child: ZoomablePdfPage(
//               pageIndex: widget.targetPage,
//               getCachedPage: widget.getCachedPage,
//               renderPage: widget.renderPage,
//               onZoomChanged: _onZoomChanged,
//               flipInProgress: true,
//             ),
//           ),
//         ),
//         // Flipping page with effect
//         Positioned.fill(
//           child: CustomPaint(
//             painter: PageFlipEffect(
//               amount: widget.flipAnimation,
//               image: currentImage,
//               backgroundColor: Colors.white,
//               radius: 0.18,
//               isRightSwipe: widget.isRightSwipe,
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildStaticPage() {
//     return ZoomablePdfPage(
//       pageIndex: widget.currentPage,
//       getCachedPage: widget.getCachedPage,
//       renderPage: widget.renderPage,
//       onZoomChanged: _onZoomChanged,
//       flipInProgress: false,
//     );
//   }
// }

// // --- 4. Page Flip Effect (Custom Painter) ---
// class PageFlipEffect extends CustomPainter {
//   PageFlipEffect({
//     required this.amount,
//     required this.image,
//     this.backgroundColor,
//     this.radius = 0.18,
//     required this.isRightSwipe,
//   }) : super(repaint: amount);

//   final Animation<double> amount;
//   final ui.Image image;
//   final Color? backgroundColor;
//   final double radius;
//   final bool isRightSwipe;

//   @override
//   void paint(ui.Canvas canvas, ui.Size size) {
//     final pos = isRightSwipe ? amount.value : 1.0 - amount.value;
//     final movX = isRightSwipe ? pos : (1.0 - pos) * 0.85;
//     final calcR = (movX < 0.20) ? radius * movX * 5 : radius;
//     final wHRatio = 1 - calcR;
//     final hWRatio = image.height / image.width;
//     final hWCorrection = (hWRatio - 1.0) / 2.0;

//     final w = size.width.toDouble();
//     final h = size.height.toDouble();
//     final c = canvas;
//     final shadowXf = (wHRatio - movX);
//     final shadowSigma = isRightSwipe
//         ? Shadow.convertRadiusToSigma(8.0 + (32.0 * shadowXf))
//         : Shadow.convertRadiusToSigma(8.0 + (32.0 * (1.0 - shadowXf)));

//     final pageRect = isRightSwipe
//         ? Rect.fromLTRB(w, 0.0, w * movX, h)
//         : Rect.fromLTRB(0.0, 0.0, w * shadowXf, h);

//     if (backgroundColor != null) {
//       c.drawRect(pageRect, Paint()..color = backgroundColor!);
//     }

//     if (isRightSwipe ? amount.value != 0 : pos != 0) {
//       c.drawRect(
//         pageRect,
//         Paint()
//           ..color = Colors.black54
//           ..maskFilter = MaskFilter.blur(BlurStyle.outer, shadowSigma),
//       );
//     }

//     final ip = Paint();
//     for (double x = 0; x < size.width; x++) {
//       final xf = (x / w);
//       final baseValue = isRightSwipe
//           ? math.cos(math.pi / 0.5 * (xf + pos))
//           : math.sin(math.pi / 0.5 * (xf - (1.0 - pos)));
//       final v = calcR * (baseValue + 1.1);
//       final xv = isRightSwipe ? (xf * wHRatio) + movX : (xf * wHRatio) - movX;
//       final sx = (xf * image.width);
//       final sr = Rect.fromLTRB(sx, 0.0, sx + 1.0, image.height.toDouble());
//       final yv = ((h * calcR * movX) * hWRatio) - hWCorrection;
//       final ds = (yv * v);
//       final dr = Rect.fromLTRB(xv * w, 0.0 - ds, xv * w + 1.1, h + ds);
//       c.drawImageRect(image, sr, dr, ip);
//     }
//   }

//   @override
//   bool shouldRepaint(PageFlipEffect oldDelegate) {
//     return oldDelegate.image != image ||
//         oldDelegate.amount.value != amount.value;
//   }
// }

// // --- 5. Zoomable PDF Page Widget ---
// class ZoomablePdfPage extends StatefulWidget {
//   final int pageIndex;
//   final PdfPageImage? Function(int) getCachedPage;
//   final Future<PdfPageImage> Function(int) renderPage;
//   final Function(bool) onZoomChanged;
//   final bool flipInProgress;

//   const ZoomablePdfPage({
//     required this.pageIndex,
//     required this.getCachedPage,
//     required this.renderPage,
//     required this.onZoomChanged,
//     this.flipInProgress = false,
//     super.key,
//   });

//   @override
//   State<ZoomablePdfPage> createState() => _ZoomablePdfPageState();
// }

// class _ZoomablePdfPageState extends State<ZoomablePdfPage> {
//   final TransformationController _transformationController =
//       TransformationController();
//   PdfPageImage? _pageImage;
//   bool _isLoading = false;
//   double _currentScale = 1.0;
//   bool _isZoomed = false;

//   @override
//   void initState() {
//     super.initState();
//     _transformationController.addListener(_onTransformChanged);
//     _loadPage();
//   }

//   @override
//   void didUpdateWidget(ZoomablePdfPage oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (oldWidget.pageIndex != widget.pageIndex) {
//       _transformationController.value = Matrix4.identity();
//       _currentScale = 1.0;
//       _isZoomed = false;
//       widget.onZoomChanged(false);
//       _loadPage();
//     }
//   }

//   @override
//   void dispose() {
//     _transformationController.removeListener(_onTransformChanged);
//     _transformationController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadPage() async {
//     final cachedPage = widget.getCachedPage(widget.pageIndex);

//     if (cachedPage != null) {
//       if (mounted) {
//         setState(() {
//           _pageImage = cachedPage;
//         });
//       }
//     } else {
//       if (mounted) {
//         setState(() {
//           _isLoading = true;
//         });
//       }

//       try {
//         final page = await widget.renderPage(widget.pageIndex + 1);
//         if (mounted) {
//           setState(() {
//             _pageImage = page;
//             _isLoading = false;
//           });
//         }
//       } catch (e) {
//         if (mounted) {
//           setState(() {
//             _isLoading = false;
//           });
//         }
//       }
//     }
//   }

//   void _onTransformChanged() {
//     final scale = _transformationController.value.getMaxScaleOnAxis();
//     final newZoomState = scale > 1.15;

//     if (newZoomState != _isZoomed) {
//       setState(() {
//         _isZoomed = newZoomState;
//         _currentScale = scale;
//       });
//       widget.onZoomChanged(newZoomState);
//     } else if ((_currentScale - scale).abs() > 0.2) {
//       setState(() {
//         _currentScale = scale;
//       });
//     }
//   }

//   void _handleDoubleTap() {
//     if (widget.flipInProgress) return;

//     if (_transformationController.value.getMaxScaleOnAxis() > 1.0) {
//       _transformationController.value = Matrix4.identity();
//     } else {
//       final Matrix4 matrix = Matrix4.identity()..scale(2.5);
//       _transformationController.value = matrix;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (_pageImage == null) {
//       return Container(
//         color: Colors.white,
//         child: _isLoading
//             ? const Center(child: CircularProgressIndicator())
//             : const SizedBox.shrink(),
//       );
//     }

//     // Disable InteractiveViewer during flip animation
//     if (widget.flipInProgress) {
//       return Container(
//         color: Colors.white,
//         child: Center(
//           child: Image.memory(
//             _pageImage!.bytes,
//             fit: BoxFit.contain,
//             gaplessPlayback: true,
//           ),
//         ),
//       );
//     }

//     return Stack(
//       children: [
//         GestureDetector(
//           onDoubleTap: _handleDoubleTap,
//           child: InteractiveViewer(
//             transformationController: _transformationController,
//             minScale: 0.5,
//             maxScale: 5.0,
//             boundaryMargin: const EdgeInsets.all(50),
//             panEnabled: true,
//             scaleEnabled: true,
//             constrained: false,
//             child: Container(
//               color: Colors.white,
//               width: MediaQuery.of(context).size.width,
//               height: MediaQuery.of(context).size.height,
//               child: Center(
//                 child: Image.memory(
//                   _pageImage!.bytes,
//                   fit: BoxFit.contain,
//                   gaplessPlayback: true,
//                 ),
//               ),
//             ),
//           ),
//         ),
//         if (_isZoomed)
//           Positioned(
//             top: 16,
//             left: 0,
//             right: 0,
//             child: Center(
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 16,
//                   vertical: 8,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.black.withOpacity(0.6),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(Icons.zoom_in, color: Colors.white, size: 16),
//                     const SizedBox(width: 8),
//                     Text(
//                       'Zoomed ${_currentScale.toStringAsFixed(1)}x',
//                       style: const TextStyle(color: Colors.white, fontSize: 12),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//       ],
//     );
//   }
// }
