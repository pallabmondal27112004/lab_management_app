import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../Provider/AssignmentProvider.dart';
import '../Provider/Model.dart';

class SimpleIDCardScannerScreen extends StatefulWidget {
  final Batch batch;
  
  const SimpleIDCardScannerScreen({super.key, required this.batch});

  @override
  State<SimpleIDCardScannerScreen> createState() => _SimpleIDCardScannerScreenState();
}

class _SimpleIDCardScannerScreenState extends State<SimpleIDCardScannerScreen> {
  MobileScannerController? cameraController;
  bool _isScanning = true;
  String? _lastScannedCode;
  bool _isProcessing = false;
  DateTime? _lastScanTime;
  
  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final status = await Permission.camera.request();
      if (status.isGranted && mounted) {
        cameraController = MobileScannerController(
          facing: CameraFacing.back,
          torchEnabled: false,
        );
        setState(() {});
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
    }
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
      ),
      body: cameraController != null
          ? Column(
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    child: MobileScanner(
                      controller: cameraController!,
                      onDetect: _onDetect,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    width: double.infinity,
                    color: Colors.black87,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.qr_code_scanner,
                          color: Colors.blue,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Scan Student ID Card',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isProcessing 
                              ? 'Processing...' 
                              : 'Position ID card in camera view',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _showManualEntryDialog,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.white),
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
                                  backgroundColor: Colors.blue,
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
                  ),
                ),
              ],
            )
          : const Center(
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
            ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning || _isProcessing || !mounted) return;
    
    // Debounce mechanism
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
      _resetScannerState();
    }
  }

  void _processScannedCode(String code) {
    if (!mounted) return;
    
    setState(() {
      _isScanning = false;
      _isProcessing = true;
    });

    try {
      String rollNumber = _extractRollNumber(code);
      
      if (rollNumber.isNotEmpty) {
        _addStudentAutomatically(rollNumber);
      } else {
        _showInvalidCodeDialog(code);
      }
    } catch (e) {
      debugPrint('Error processing scanned code: $e');
      _resetScannerState();
    }
  }

  String _extractRollNumber(String scannedCode) {
    try {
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
      
      return '';
    } catch (e) {
      debugPrint('Error extracting roll number: $e');
      return scannedCode.trim();
    }
  }

  void _addStudentAutomatically(String rollNumber) {
    if (!mounted) return;
    
    try {
      final provider = context.read<AssignmentProvider>();
      final success = provider.addStudentToBatch(
        widget.batch.id,
        rollNumber,
        customName: null,
      );
      
      if (mounted) {
        if (success) {
          _showSuccessMessage(rollNumber);
        } else {
          _showStudentExistsMessage(rollNumber);
        }
        _resetScannerState();
      }
    } catch (e) {
      debugPrint('Error adding student: $e');
      _resetScannerState();
    }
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

  void _showSuccessMessage(String rollNumber) {
    if (!mounted) return;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Student $rollNumber added successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.fixed,
            duration: const Duration(seconds: 2),
            margin: null,
          ),
        );
      }
    });
  }

  void _showStudentExistsMessage(String rollNumber) {
    if (!mounted) return;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Student $rollNumber already exists!'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.fixed,
            duration: const Duration(seconds: 2),
            margin: null,
          ),
        );
      }
    });
  }

  void _showInvalidCodeDialog(String code) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invalid Code'),
        content: Text('Could not extract roll number from: $code'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetScannerState();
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
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Student Manually'),
        content: TextField(
          controller: rollController,
          decoration: const InputDecoration(
            labelText: 'Roll Number',
            hintText: 'e.g., BCA23-001',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final roll = rollController.text.trim();
              if (roll.isNotEmpty) {
                final success = context.read<AssignmentProvider>().addStudentToBatch(
                  widget.batch.id,
                  roll,
                  customName: null,
                );
                
                Navigator.pop(context);
                
                if (success) {
                  _showSuccessMessage(roll);
                } else {
                  _showStudentExistsMessage(roll);
                }
              }
            },
            child: const Text('Add Student'),
          ),
        ],
      ),
    );
  }
}