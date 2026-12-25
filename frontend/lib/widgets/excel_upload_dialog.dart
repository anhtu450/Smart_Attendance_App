import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../services/api_client.dart';
import '../app_theme.dart';

enum UploadState { idle, selected, uploading }

class ExcelUploadDialog extends StatefulWidget {
  final String? classCode;
  final bool isUpdate;
  final VoidCallback onSuccess;

  const ExcelUploadDialog({
    super.key,
    this.classCode,
    this.isUpdate = false,
    required this.onSuccess,
  });

  @override
  State<ExcelUploadDialog> createState() => _ExcelUploadDialogState();
}

class _ExcelUploadDialogState extends State<ExcelUploadDialog> {
  UploadState _state = UploadState.idle;
  PlatformFile? _selectedFile;
  CancelToken? _cancelToken;

  final _formKey = GlobalKey<FormState>();
  final _tenLopCtrl = TextEditingController();
  final _phongHocCtrl = TextEditingController();

  static const int _maxFileSize = 5 * 1024 * 1024; // 5MB

  @override
  void dispose() {
    _cancelToken?.cancel('Người dùng đóng hộp thoại');
    _tenLopCtrl.dispose();
    _phongHocCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (!widget.isUpdate && !_formKey.currentState!.validate()) {
      return;
    }

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xls', 'xlsx'],
        withData: kIsWeb, // Required to get bytes on Web
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        if (file.size > _maxFileSize) {
          _showError('File vượt quá giới hạn 5MB. Vui lòng chọn file nhỏ hơn.');
          return;
        }

        setState(() {
          _selectedFile = file;
          _state = UploadState.selected;
        });
      }
    } catch (e) {
      _showError('Lỗi khi chọn file: $e');
    }
  }

  Future<void> _uploadFile() async {
    if (_selectedFile == null) return;

    setState(() {
      _state = UploadState.uploading;
    });

    _cancelToken = CancelToken();

    try {
      MultipartFile multipartFile;

      if (kIsWeb) {
        // Platform Web: Dùng bytes
        if (_selectedFile!.bytes == null) {
          throw Exception("Dữ liệu file trống (Web).");
        }
        multipartFile = MultipartFile.fromBytes(
          _selectedFile!.bytes!,
          filename: _selectedFile!.name,
        );
      } else {
        // Platform Mobile/Desktop: Dùng đường dẫn vật lý (path)
        if (_selectedFile!.path == null) {
          throw Exception("Không tìm thấy đường dẫn file (Mobile).");
        }
        multipartFile = await MultipartFile.fromFile(
          _selectedFile!.path!,
          filename: _selectedFile!.name,
        );
      }

      final formData = FormData.fromMap({'file': multipartFile});

      final dio = ApiClient().dio;
      // Gọi API tương ứng với chế độ
      final endpoint = widget.isUpdate
          ? '/lophocphan/${widget.classCode}/sync-students'
          : '/lophocphan/import-students';

      final response = await dio.post(
        endpoint,
        data: formData,
        cancelToken: _cancelToken,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nhập danh sách sinh viên thành công!'),
              backgroundColor: AppColors.success,
            ),
          );
          widget.onSuccess();
        }
      } else {
        _showError('Tải lên thất bại. Vui lòng thử lại.');
        if (mounted) {
          setState(() {
            _state = UploadState.selected;
          });
        }
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        debugPrint('Upload cancelled');
      } else {
        String msg = 'Lỗi mạng hoặc máy chủ phản hồi lỗi.';
        try {
          if (e.response?.data is Map) {
            msg = e.response?.data?['message'] ?? msg;
          } else if (e.response?.data is String) {
            msg = 'Lỗi máy chủ (${e.response?.statusCode}).';
          }
        } catch (_) {}
        _showError(msg);
        if (mounted) {
          setState(() {
            _state = UploadState.selected;
          });
        }
      }
    } catch (e) {
      _showError('Đã xảy ra lỗi không xác định.');
      if (mounted) {
        setState(() {
          _state = UploadState.selected;
        });
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = AppColors.primaryContainer;

    return PopScope(
      canPop: _state != UploadState.uploading,
      child: AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceContainerDark
            : AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          widget.isUpdate
              ? 'Cập nhật danh sách sinh viên'
              : 'Nhập danh sách sinh viên',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
          ),
        ),
        content: _buildContent(isDark, primaryColor),
        actionsAlignment: MainAxisAlignment.center,
        actions: _buildActions(isDark, primaryColor),
      ),
    );
  }

  Widget _buildContent(bool isDark, Color primaryColor) {
    if (_state == UploadState.idle) {
      return Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.file_upload_outlined, size: 48, color: primaryColor),
            const SizedBox(height: 16),
            Text(
              'Chọn file Excel (.xls, .xlsx) để tải lên danh sách sinh viên.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppColors.outlineDark : AppColors.outline,
              ),
            ),
          ],
        ),
      );
    } else if (_state == UploadState.selected) {
      final sizeKb = (_selectedFile!.size / 1024).toStringAsFixed(1);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file, color: primaryColor, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedFile!.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.onSurfaceDark
                              : AppColors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$sizeKb KB',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.outlineDark
                              : AppColors.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 20),
          CircularProgressIndicator(),
          SizedBox(height: 24),
          Text(
            'Đang xử lý dữ liệu...',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 10),
        ],
      );
    }
  }

  List<Widget> _buildActions(bool isDark, Color primaryColor) {
    if (_state == UploadState.uploading) {
      return [
        TextButton(
          onPressed: () {
            _cancelToken?.cancel('Người dùng đã hủy upload');
            Navigator.of(context).pop();
          },
          child: const Text(
            'Hủy tải lên',
            style: TextStyle(color: Colors.redAccent),
          ),
        ),
      ];
    }

    return [
      TextButton(
        onPressed: () {
          if (_state == UploadState.selected) {
            setState(() => _state = UploadState.idle);
          } else {
            Navigator.of(context).pop();
          }
        },
        child: Text(
          _state == UploadState.selected ? 'Chọn file khác' : 'Hủy bỏ',
          style: TextStyle(
            color: isDark ? AppColors.outlineDark : AppColors.outline,
          ),
        ),
      ),
      ElevatedButton(
        onPressed: _state == UploadState.idle
            ? _pickFile
            : (_state == UploadState.uploading ? null : _uploadFile),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          disabledBackgroundColor: primaryColor.withValues(alpha: 0.6),
        ),
        child: _state == UploadState.uploading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(_state == UploadState.idle ? 'Chọn File' : 'Tải lên & Nhập'),
      ),
    ];
  }
}
