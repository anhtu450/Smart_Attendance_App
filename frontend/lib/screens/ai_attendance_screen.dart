import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_theme.dart';
import '../services/api_client.dart';

import '../models/ai_attendance_model.dart';

// --- Screen ---
class AiAttendanceScreen extends StatefulWidget {
  final String? courseId;
  final String? courseCode;
  final String? className;
  const AiAttendanceScreen({
    super.key,
    this.courseId,
    this.courseCode,
    this.className,
  });

  @override
  State<AiAttendanceScreen> createState() => _AiAttendanceScreenState();
}

class _AiAttendanceScreenState extends State<AiAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;
  String? _cameraInitError;

  // API Integration state
  bool _isProcessing = false;
  bool _isAutoMode = false; // Chế độ mặc định là Thủ công
  Timer? _autoScanTimer;

  // Ngưỡng tin cậy AI (0.0 - 1.0), mặc định 85%
  double _aiConfidenceThreshold = 0.6;

  // ignore: unused_field
  FaceRecognitionResponse? _lastResponse;
  MatchedStudent?
  _lastRecognizedStudent; // Để hiển thị Overlay trong chế độ tự động
  Timer? _overlayHideTimer;

  // Preview ảnh trước khi gửi (chế độ Thủ công)
  XFile? _previewImageFile;

  final Dio _dio = ApiClient().dio;

  String get _statusText {
    if (!_isAutoMode && !_isProcessing) {
      return 'Chế độ Toàn cảnh: Sẵn sàng chụp';
    }
    if (_isProcessing) return 'Đang xử lý hình ảnh...';
    if (_isAutoMode) {
      if (_lastRecognizedStudent != null) {
        return 'Đã nhận diện: ${_lastRecognizedStudent!.hoTen}';
      }
      return 'Đang quét liên tục...';
    }
    return 'Chờ quét...';
  }

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _initCamera();
    _loadAiThreshold();
    _updateOrientation();
  }

  void _updateOrientation() {
    if (_isAutoMode) {
      // Chế độ Quét Cá Nhân: Khóa cố định chiều dọc
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    } else {
      // Chế độ Quét Toàn Cảnh (Thủ công): Cho phép xoay cả dọc và ngang
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  Future<void> _loadAiThreshold() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        // SharedPreferences lưu dưới dạng % (50-100), chuyển sang 0.0-1.0 để gửi API
        final savedPercent = prefs.getDouble('ai_confidence_threshold') ?? 60.0;
        _aiConfidenceThreshold = savedPercent / 100.0;
      });
    }
  }

  int _currentCameraIndex = 0;

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![_currentCameraIndex],
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
            _cameraInitError = null;
          });
          _startAutoScanIfEnabled();
        }
      } else {
        if (mounted) {
          setState(
            () => _cameraInitError = 'Không tìm thấy camera trên thiết bị',
          );
        }
      }
    } catch (e) {
      debugPrint('Lỗi khởi tạo camera: $e');
      if (mounted) {
        setState(() => _cameraInitError = 'Lỗi Camera: $e');
      }
    }
  }

  void _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;

    if (_isFlashOn && _cameraController != null) {
      await _cameraController!.setFlashMode(FlashMode.off);
      _isFlashOn = false;
    }

    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras!.length;

    setState(() {
      _isCameraInitialized = false;
    });

    await _cameraController?.dispose();
    _initCamera();
  }

  void _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      if (_isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
        setState(() { _isFlashOn = false; });
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch); 
        setState(() { _isFlashOn = true; });
      }
    } catch (e) {
      debugPrint("Lỗi bật/tắt flash: $e");
    }
  }

  void _startAutoScanIfEnabled() {
    _autoScanTimer?.cancel();
    if (_isAutoMode && _cameraController != null) {
      _autoScanTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (!_isProcessing) {
          _captureAndRecognize(isManual: false);
        }
      });
    }
  }

  void _toggleMode(bool isAuto) {
    setState(() {
      _isAutoMode = isAuto;
      _lastResponse = null;
      _lastRecognizedStudent = null;
    });
    _updateOrientation();
    if (_isAutoMode) {
      _startAutoScanIfEnabled();
    } else {
      _autoScanTimer?.cancel();
    }
  }

  @override
  void dispose() {
    // Trả lại hướng màn hình dọc mặc định cho toàn bộ ứng dụng
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    _autoScanTimer?.cancel();
    _overlayHideTimer?.cancel();
    _pulseCtrl.dispose();
    if (_isFlashOn && _cameraController != null) {
      _cameraController!.setFlashMode(FlashMode.off);
    }
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _captureAndRecognize({required bool isManual}) async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isProcessing) {
      return;
    }

    if (isManual) {
      try {
        final XFile imageFile = await _cameraController!.takePicture();
        if (mounted) {
          await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
          // Hiển thị preview thay vì pop ngay
          if (mounted) setState(() => _previewImageFile = imageFile);
        }
      } catch (e) {
        debugPrint('Lỗi chụp ảnh: $e');
      }
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final XFile imageFile = await _cameraController!.takePicture();
      
      // LOG: Kiểm tra đường dẫn ảnh vừa chụp trên thiết bị
      debugPrint('📸 [DEBUG] Đường dẫn ảnh chụp: ${imageFile.path}');

      String fileName = imageFile.name;
      if (fileName.isEmpty) fileName = 'capture.jpg';
      
      // LOG: Kiểm tra tên file chuẩn bị gửi đi
      debugPrint('🚀 [DEBUG] Tên file chuẩn bị gửi: $fileName');

      MultipartFile multipartFile;
      if (kIsWeb) {
        var bytes = await imageFile.readAsBytes();
        multipartFile = MultipartFile.fromBytes(bytes, filename: fileName);
      } else {
        multipartFile = await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        );
      }

      FormData formData = FormData.fromMap({'file': multipartFile});

      // Use real API integration via dio
      final String endpoint =
          '/diemdanh/recognize-and-save'
          '?lopHocPhanId=${widget.courseId ?? "00000000-0000-0000-0000-000000000000"}'
          '&confidenceThreshold=$_aiConfidenceThreshold';

      final response = await _dio.post(
        endpoint,
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 200 && response.data != null) {
        final responseData = response.data;
        final result = FaceRecognitionResponse.fromJson(responseData);

        if (mounted) {
          setState(() {
            _lastResponse = result;

            if (result.matchedStudents.isNotEmpty) {
              _lastRecognizedStudent = result.matchedStudents.first;
              // Xóa Overlay name sau 3 giây trong Auto Mode
              _overlayHideTimer?.cancel();
              _overlayHideTimer = Timer(const Duration(seconds: 3), () {
                if (mounted) setState(() => _lastRecognizedStudent = null);
              });
            }
          });
        }
      } else {
        throw Exception('API trả về mã lỗi: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Lỗi điểm danh tự động: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _pickImageFromGallery() async {
    if (_isProcessing) return;

    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.image,
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        if (mounted) {
          await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
          if (mounted) {
            Navigator.pop(context, file); // Return PlatformFile
          }
        }
      }
    } catch (e) {
      debugPrint('Lỗi tải ảnh: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lỗi tải ảnh từ thư viện')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          final isLandscape = orientation == Orientation.landscape;

          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Live Camera Preview
                if (_isCameraInitialized && _cameraController != null)
                  Center(child: CameraPreview(_cameraController!))
                else if (_cameraInitError != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text(
                        _cameraInitError!,
                        style: const TextStyle(color: Colors.red, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryContainer,
                    ),
                  ),

                // Dark overlay to simulate camera UI contrast
                Container(color: Colors.black.withValues(alpha: 0.15)),

                // Preview Overlay: hiển thị ảnh đã chụp để xác nhận
                if (_previewImageFile != null)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black,
                      child: Column(
                        children: [
                          // Header
                          SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.close, color: Colors.white, size: 28),
                                    onPressed: () => setState(() => _previewImageFile = null),
                                  ),
                                  const Spacer(),
                                  const Text(
                                    'Xác nhận ảnh',
                                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                  const Spacer(),
                                  const SizedBox(width: 48),
                                ],
                              ),
                            ),
                          ),
                          // Image preview
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: kIsWeb
                                    ? Image.network(_previewImageFile!.path, fit: BoxFit.contain)
                                    : Image.file(File(_previewImageFile!.path), fit: BoxFit.contain),
                              ),
                            ),
                          ),
                          // Action buttons
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => setState(() => _previewImageFile = null),
                                    icon: const Icon(Icons.refresh, color: Colors.white),
                                    label: const Text('Chụp lại', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.white54),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      final file = _previewImageFile;
                                      setState(() => _previewImageFile = null);
                                      Navigator.pop(context, file);
                                    },
                                    icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                                    label: const Text('Gửi ảnh', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryContainer,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 2. Top Bar (Transparent AppBar)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AppBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () async {
                        await SystemChrome.setPreferredOrientations([
                          DeviceOrientation.portraitUp,
                        ]);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                    title: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/logo_dainam.png',
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Đại học Đại Nam',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      IconButton(
                        icon: Icon(
                          _isFlashOn ? Icons.flash_on : Icons.flash_off,
                          color: Colors.white,
                        ),
                        onPressed: _toggleFlash,
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),

                // 3. Status Pill
                Positioned(
                  top: isLandscape ? 56 : 100,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (context, child) {
                              return Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _isProcessing
                                      ? Colors.orange
                                      : (_isAutoMode
                                            ? AppColors.success.withValues(
                                                alpha: 0.5 + (_pulseCtrl.value * 0.5),
                                              )
                                            : Colors.grey),
                                  shape: BoxShape.circle,
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _statusText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 4. Bảng thông báo AI (thay thế cho khung quét giữa màn hình)
                if (_isAutoMode && _lastRecognizedStudent != null)
                  Positioned(
                    bottom: 120, // Nằm ngay trên Bottom Controls
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.success, width: 2),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.success,
                            child: Icon(Icons.check, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (widget.className != null &&
                                          widget.className!.isNotEmpty)
                                      ? 'Lớp: ${widget.className}'
                                      : (widget.courseCode != null &&
                                            widget.courseCode!.isNotEmpty)
                                      ? 'Mã HP: ${widget.courseCode}'
                                      : 'Lớp: ${widget.courseId ?? "Chưa rõ"}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  _lastRecognizedStudent!.hoTen,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'MSSV: ${_lastRecognizedStudent!.maSV} - Độ tương đồng: ${_lastRecognizedStudent!.confidence.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 5. Bottom Controls
                Positioned(
                  bottom: isLandscape ? 12 : 30,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      // Nếu là Manual Mode -> Hiển thị nút Chụp và các nút chức năng ở dưới đáy như mặc định
                      if (!_isAutoMode)
                        Container(
                          margin: EdgeInsets.only(bottom: isLandscape ? 10 : 24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              // Nút Tải ảnh (Gallery)
                              GestureDetector(
                                onTap: _pickImageFromGallery,
                                child: Container(
                                  width: isLandscape ? 44 : 50,
                                  height: isLandscape ? 44 : 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.5),
                                    border: Border.all(
                                      color: Colors.white70,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.photo_library,
                                    color: Colors.white,
                                    size: isLandscape ? 20 : 24,
                                  ),
                                ),
                              ),

                              // Nút Chụp Ảnh
                              GestureDetector(
                                onTap: () => _captureAndRecognize(isManual: true),
                                child: Container(
                                  width: isLandscape ? 66 : 80,
                                  height: isLandscape ? 66 : 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      width: isLandscape ? 3 : 4,
                                    ),
                                    color: _isProcessing
                                        ? Colors.orange.withValues(alpha: 0.3)
                                        : Colors.white.withValues(alpha: 0.3),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: isLandscape ? 50 : 60,
                                      height: isLandscape ? 50 : 60,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _isProcessing
                                            ? Colors.orange
                                            : Colors.white,
                                      ),
                                      child: Center(
                                        child: Icon(
                                          _isProcessing
                                              ? Icons.hourglass_top
                                              : Icons.camera_alt,
                                          color: _isProcessing
                                              ? Colors.white
                                              : Colors.black87,
                                          size: isLandscape ? 24 : 30,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Nút Đảo Camera
                              GestureDetector(
                                onTap: _switchCamera,
                                child: Container(
                                  width: isLandscape ? 44 : 50,
                                  height: isLandscape ? 44 : 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.5),
                                    border: Border.all(
                                      color: Colors.white70,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.flip_camera_ios,
                                    color: Colors.white,
                                    size: isLandscape ? 20 : 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          margin: EdgeInsets.only(bottom: isLandscape ? 10 : 24, right: 30),
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _switchCamera,
                            child: Container(
                              width: isLandscape ? 44 : 50,
                              height: isLandscape ? 44 : 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.5),
                                border: Border.all(
                                  color: Colors.white70,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.flip_camera_ios,
                                color: Colors.white,
                                size: isLandscape ? 20 : 24,
                              ),
                            ),
                          ),
                        ),

                      // Text Switcher Modes
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => _toggleMode(false),
                            child: Text(
                              'Quét Toàn Cảnh',
                              style: TextStyle(
                                color: !_isAutoMode
                                    ? AppColors.primaryContainer
                                    : Colors.white70,
                                fontSize: isLandscape ? 15 : 18,
                                fontWeight: !_isAutoMode
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          SizedBox(width: isLandscape ? 30 : 40),
                          GestureDetector(
                            onTap: () => _toggleMode(true),
                            child: Text(
                              'Quét Cá Nhân',
                              style: TextStyle(
                                color: _isAutoMode
                                    ? AppColors.primaryContainer
                                    : Colors.white70,
                                fontSize: isLandscape ? 15 : 18,
                                fontWeight: _isAutoMode
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
