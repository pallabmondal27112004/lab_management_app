import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../Provider/AssignmentProvider.dart';
import '../Provider/Model.dart';

class IDCardScannerScreen extends StatefulWidget {
  final Batch batch;
  
  const IDCardScannerScreen({super.key, required this.batch});

  @override
  State<IDCardScannerScreen> createState() => _IDCardScannerScreenState();
}

class _IDCardScannerScreenState extends State<IDCardScannerScreen> {
  MobileScannerController? cameraController;
  bool _isScanning = true;
  String? _lastScannedCode;
  bool _isProcessing = false;
  bool _isInitialized = false;
  DateTime? _lastScanTime;
  
  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      await _requestCameraPermission();
      if (mounted) {
        cameraController = MobileScannerController(
          facing: CameraFacing.back,
          torchEnabled: false,
        );
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
      if (mounted) {
        _showErrorDialog('Failed to initialize camera: $e');
      }
    }
  }

  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isDenied) {
      _showPermissionDialog();
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera Permission Required'),
        content: const Text('This app needs camera permission to scan ID cards. Please grant permission in settings.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Scan ID Card - ${widget.batch.name}'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => _toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
          IconButton(
            onPressed: () => _switchCamera(),
            icon: const Icon(Icons.flip_camera_ios),
          ),
        ],
      ),
      body: _isInitialized && cameraController != null
          ? Stack(
              fit: StackFit.expand,
              children: [
                // Camera View
                MobileScanner(
                  controller: cameraController!,
                  onDetect: _onDetect,
                  errorBuilder: (context, error, child) {
                    return _buildErrorWidget(error.toString());
                  },
                ),
                
                // Overlay with scanning frame
                _buildScanningOverlay(),
                
                // Bottom instruction panel
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: _buildInstructionPanel(),
                  ),
                ),
              ],
            )
          : _buildLoadingWidget(),
    );
  }

  Widget _buildScanningOverlay() {
    return Positioned.fill(
      child: CustomPaint(
        painter: ScannerOverlayPainter(),
      ),
    );
  }

  Widget _buildInstructionPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.8),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[600],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.qr_code_scanner,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Scan Student ID Card',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Students will be added automatically after scanning',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _showManualEntryDialog(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.white),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Manual Entry',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[600],
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning || _isProcessing || !mounted) return;
    
    // Debounce mechanism - prevent scanning too frequently
    final now = DateTime.now();
    if (_lastScanTime != null && now.difference(_lastScanTime!).inMilliseconds < 2000) {
      return;
    }
    
    try {
      final List<Barcode> barcodes = capture.barcodes;
      for (final barcode in barcodes) {
        final String? code = barcode.rawValue;
        if (code != null && code.isNotEmpty && code != _lastScannedCode) {
          _lastScanTime = now;
          _lastScannedCode = code;
          _processScannedCode(code);
          break;
        }
      }
    } catch (e) {
      debugPrint('Error processing barcode: $e');
      if (mounted) {
        _showErrorDialog('Error scanning code: $e');
        setState(() {
          _isScanning = true;
          _isProcessing = false;
        });
      }
    }
  }

  void _processScannedCode(String code) {
    if (!mounted) return;
    
    setState(() {
      _isScanning = false;
      _isProcessing = true;
    });

    try {
      // Extract roll number from scanned code
      String rollNumber = _extractRollNumber(code);
      
      if (rollNumber.isNotEmpty) {
        _showStudentConfirmationDialog(rollNumber);
      } else {
        _showInvalidCodeDialog(code);
      }
    } catch (e) {
      debugPrint('Error processing scanned code: $e');
      if (mounted) {
        _showErrorDialog('Error processing scanned code: $e');
        setState(() {
          _isScanning = true;
          _isProcessing = false;
        });
      }
    }
  }

  String _extractRollNumber(String scannedCode) {
    try {
      // Try to extract roll number from various formats
      // This is a simple implementation - you can enhance based on your ID card format
      
      // Pattern 1: Direct roll number (e.g., "BCA23-001")
      RegExp rollPattern = RegExp(r'[A-Z]{2,4}\d{2}-\d{3}');
      Match? match = rollPattern.firstMatch(scannedCode);
      if (match != null) {
        return match.group(0)!;
      }
      
      // Pattern 2: Roll number with prefix (e.g., "ROLL:BCA23-001")
      RegExp rollWithPrefix = RegExp(r'ROLL:([A-Z]{2,4}\d{2}-\d{3})');
      match = rollWithPrefix.firstMatch(scannedCode);
      if (match != null) {
        return match.group(1)!;
      }
      
      // Pattern 3: JSON format (e.g., {"roll":"BCA23-001"})
      RegExp jsonPattern = RegExp(r'"roll"\s*:\s*"([A-Z]{2,4}\d{2}-\d{3})"');
      match = jsonPattern.firstMatch(scannedCode);
      if (match != null) {
        return match.group(1)!;
      }
      
      // Pattern 4: Simple alphanumeric codes (for testing)
      if (scannedCode.length >= 3 && scannedCode.length <= 20) {
        return scannedCode.trim();
      }
      
      // If no pattern matches, return empty string
      return '';
    } catch (e) {
      debugPrint('Error extracting roll number: $e');
      return scannedCode.trim();
    }
  }

  void _showStudentConfirmationDialog(String rollNumber) {
    // Automatically add student without showing dialog
    _addStudentAutomatically(rollNumber);
  }

  void _addStudentAutomatically(String rollNumber) {
    if (!mounted) return;
    
    try {
      final provider = context.read<AssignmentProvider>();
      
      // Try to add student automatically with auto-generated name
      final success = provider.addStudentToBatch(
        widget.batch.id,
        rollNumber,
        customName: null, // This will use auto-generated name
      );
      
      if (mounted) {
        if (success) {
          _showSuccessMessage(rollNumber);
        } else {
          _showStudentExistsDialog(rollNumber);
        }
        
        setState(() {
          _isScanning = true;
          _isProcessing = false;
          _lastScannedCode = null;
        });
      }
    } catch (e) {
      debugPrint('Error adding student: $e');
      if (mounted) {
        _showErrorDialog('Error adding student: $e');
        setState(() {
          _isScanning = true;
          _isProcessing = false;
        });
      }
    }
  }

  void _showStudentExistsDialog(String rollNumber) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Student Already Exists'),
        content: Text('Student with roll number $rollNumber is already in this batch.'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (mounted) {
                setState(() {
                  _isScanning = true;
                  _isProcessing = false;
                  _lastScannedCode = null;
                });
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showInvalidCodeDialog(String code) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invalid ID Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Could not extract roll number from scanned code:'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                code,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (mounted) {
                setState(() {
                  _isScanning = true;
                  _isProcessing = false;
                  _lastScannedCode = null;
                });
              }
            },
            child: const Text('Try Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showManualEntryDialog();
            },
            child: const Text('Manual Entry'),
          ),
        ],
      ),
    );
  }

  void _showManualEntryDialog() {
    final TextEditingController rollController = TextEditingController();
    final TextEditingController nameController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Student Manually'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rollController,
              decoration: const InputDecoration(
                labelText: 'Roll Number *',
                hintText: 'e.g., BCA23-001',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Student Name (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final roll = rollController.text.trim();
              final name = nameController.text.trim();
              
              if (roll.isNotEmpty) {
                final success = context.read<AssignmentProvider>().addStudentToBatch(
                  widget.batch.id,
                  roll,
                  customName: name.isEmpty ? null : name,
                );
                
                Navigator.pop(context);
                
                if (success) {
                  _showSuccessMessage(roll);
                } else {
                  // Use a safer approach to show SnackBar
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Student $roll already exists in this batch!'),
                          backgroundColor: Colors.orange[600],
                          behavior: SnackBarBehavior.fixed, // Changed from floating to fixed
                          duration: const Duration(seconds: 2),
                          margin: null, // Remove margin for fixed behavior
                        ),
                      );
                    }
                  });
                }
              }
            },
            child: const Text('Add Student'),
          ),
        ],
      ),
    );
  }

  void _showSuccessMessage(String rollNumber) {
    if (!mounted) return;
    
    // Use a safer approach to show SnackBar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Student $rollNumber added successfully!'),
            backgroundColor: Colors.green[600],
            behavior: SnackBarBehavior.fixed, // Changed from floating to fixed
            duration: const Duration(seconds: 2),
            margin: null, // Remove margin for fixed behavior
          ),
        );
      }
    });
  }

  void _toggleTorch() {
    try {
      cameraController?.toggleTorch();
    } catch (e) {
      debugPrint('Error toggling torch: $e');
    }
  }

  void _switchCamera() {
    try {
      cameraController?.switchCamera();
    } catch (e) {
      debugPrint('Error switching camera: $e');
    }
  }

  Widget _buildLoadingWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.blue),
          SizedBox(height: 16),
          Text(
            'Initializing Camera...',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 64,
          ),
          const SizedBox(height: 16),
          const Text(
            'Camera Error',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              error,
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _reinitializeCamera,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _reinitializeCamera() {
    setState(() {
      _isInitialized = false;
      _isScanning = true;
      _isProcessing = false;
      _lastScannedCode = null;
      _lastScanTime = null;
    });
    cameraController?.dispose();
    cameraController = null;
    _initializeCamera();
  }

  void _resetScannerState() {
    if (mounted) {
      setState(() {
        _isScanning = true;
        _isProcessing = false;
        _lastScannedCode = null;
        _lastScanTime = null;
      });
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetScannerState();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// Simple and reliable scanner overlay painter
class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scanAreaSize = size.width * 0.7;
    final double left = (size.width - scanAreaSize) / 2;
    final double top = (size.height - scanAreaSize) / 2;
    final double right = left + scanAreaSize;
    final double bottom = top + scanAreaSize;

    // Draw semi-transparent overlay
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(12),
      ))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(overlayPath, overlayPaint);

    // Draw corner brackets
    final borderPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const double cornerLength = 30.0;

    // Top-left corner
    canvas.drawLine(Offset(left, top + cornerLength), Offset(left, top), borderPaint);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLength, top), borderPaint);

    // Top-right corner
    canvas.drawLine(Offset(right - cornerLength, top), Offset(right, top), borderPaint);
    canvas.drawLine(Offset(right, top), Offset(right, top + cornerLength), borderPaint);

    // Bottom-left corner
    canvas.drawLine(Offset(left, bottom - cornerLength), Offset(left, bottom), borderPaint);
    canvas.drawLine(Offset(left, bottom), Offset(left + cornerLength, bottom), borderPaint);

    // Bottom-right corner
    canvas.drawLine(Offset(right - cornerLength, bottom), Offset(right, bottom), borderPaint);
    canvas.drawLine(Offset(right, bottom), Offset(right, bottom - cornerLength), borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}