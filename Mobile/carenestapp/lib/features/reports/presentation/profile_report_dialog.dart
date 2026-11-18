import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../data/profile_report_service.dart';

class ProfileReportDialog extends StatefulWidget {
  const ProfileReportDialog({
    super.key,
    required this.targetUserId,
    required this.profileName,
    required this.service,
  });

  final String targetUserId;
  final String profileName;
  final ProfileReportService service;

  @override
  State<ProfileReportDialog> createState() => _ProfileReportDialogState();
}

class _ProfileReportDialogState extends State<ProfileReportDialog> {
  static const _maxImageBytes = 5 * 1024 * 1024;
  static const _maxVideoBytes = 25 * 1024 * 1024;
  static const _maxTotalBytes = 50 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _evidence = TextEditingController();
  final _picker = ImagePicker();
  final _files = <ApiFile>[];
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _evidence.dispose();
    super.dispose();
  }

  Future<ApiFile> _prepareFile(XFile file) async {
    final extension = file.name.split('.').last.toLowerCase();
    final mimeType = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'mp4' => 'video/mp4',
      _ => null,
    };
    if (mimeType == null) {
      throw const FormatException(
        'Chỉ nhận ảnh JPG, PNG, WEBP hoặc video MP4.',
      );
    }
    final length = await file.length();
    final limit = mimeType == 'video/mp4' ? _maxVideoBytes : _maxImageBytes;
    if (length == 0 || length > limit) {
      throw FormatException(
        mimeType == 'video/mp4'
            ? 'Video phải có dung lượng tối đa 25 MB.'
            : 'Mỗi ảnh phải có dung lượng tối đa 5 MB.',
      );
    }
    return ApiFile(
      bytes: await file.readAsBytes(),
      filename: file.name,
      mimeType: mimeType,
    );
  }

  Future<void> _addFiles(List<XFile> chosen) async {
    if (chosen.isEmpty) return;
    try {
      final pending = <ApiFile>[];
      for (final file in chosen) {
        pending.add(await _prepareFile(file));
      }
      final combined = [..._files, ...pending];
      final images = combined.where((file) => file.mimeType != 'video/mp4');
      final videos = combined.where((file) => file.mimeType == 'video/mp4');
      if (images.length > 5 || videos.length > 1) {
        throw const FormatException('Tối đa 5 ảnh và 1 video cho mỗi báo cáo.');
      }
      if (combined.fold<int>(0, (sum, file) => sum + file.bytes.length) >
          _maxTotalBytes) {
        throw const FormatException('Tổng dung lượng tệp không quá 50 MB.');
      }
      if (!mounted) return;
      setState(() {
        _files.addAll(pending);
        _error = null;
      });
      _formKey.currentState?.validate();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is FormatException
            ? error.message
            : 'Không thể đọc tệp đã chọn. Vui lòng thử lại.',
      );
    }
  }

  Future<void> _pickImages() async {
    try {
      await _addFiles(await _picker.pickMultiImage());
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể chọn ảnh. Vui lòng thử lại.');
      }
    }
  }

  Future<void> _pickVideo() async {
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file != null) await _addFiles([file]);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể chọn video. Vui lòng thử lại.');
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.service.submit(
        targetUserId: widget.targetUserId,
        reason: _reason.text,
        evidence: _evidence.text,
        files: _files,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể gửi báo cáo. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Báo cáo hồ sơ'),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hồ sơ: ${widget.profileName}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _reason,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Lý do báo cáo *',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final length = value?.trim().length ?? 0;
                if (length < 5 || length > 500) {
                  return 'Lý do báo cáo phải từ 5 đến 500 ký tự.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _evidence,
              minLines: 2,
              maxLines: 4,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Mô tả bằng chứng (không bắt buộc)',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                final length = value?.trim().length ?? 0;
                if (length + _files.length * 128 > 2000) {
                  return 'Mô tả quá dài so với số tệp đính kèm.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _pickImages,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Thêm ảnh'),
                ),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _pickVideo,
                  icon: const Icon(Icons.video_file_outlined),
                  label: const Text('Thêm video'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Tối đa 5 ảnh (5 MB/ảnh), 1 video MP4 (25 MB); tổng 50 MB.',
              style: TextStyle(fontSize: 12, color: CareNestColors.muted),
            ),
            for (var index = 0; index < _files.length; index++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _files[index].mimeType == 'video/mp4'
                      ? Icons.video_file_outlined
                      : Icons.image_outlined,
                ),
                title: Text(
                  _files[index].filename,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: 'Xóa tệp',
                  onPressed: _submitting
                      ? null
                      : () {
                          setState(() => _files.removeAt(index));
                          _formKey.currentState?.validate();
                        },
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: CareNestColors.danger),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
        child: const Text('Hủy'),
      ),
      FilledButton.icon(
        onPressed: _submitting ? null : _submit,
        icon: _submitting
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.flag_outlined),
        label: Text(_submitting ? 'Đang gửi...' : 'Gửi báo cáo'),
      ),
    ],
  );
}
