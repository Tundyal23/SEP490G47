import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/carenest_account_trigger.dart';
import '../../../shared/widgets/site_chrome.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/models/authenticated_user.dart';
import '../../profile/data/profile_service.dart';
import '../data/verification_service.dart';
import '../data/face_camera_session.dart';
import 'face_capture_dialog.dart';
import 'verification_components.dart';
import 'verification_formatting.dart';

class VerificationEditor extends StatefulWidget {
  const VerificationEditor({
    super.key,
    required this.user,
    required this.service,
    this.requestId,
    this.profileLoader,
    this.faceCameraFactory,
  });
  final AuthenticatedUser user;
  final VerificationService service;
  final String? requestId;
  final Future<Map<String, dynamic>> Function()? profileLoader;
  final FaceCameraSession Function()? faceCameraFactory;
  @override
  State<VerificationEditor> createState() => _VerificationEditorState();
}

class _VerificationEditorState extends State<VerificationEditor> {
  late Future<void> loading;
  Map<String, dynamic>? request;
  Map<String, dynamic> profile = {};
  final files = <int, ApiFile>{};
  int type = 1;
  String? certificateId;
  bool createNewCertificate = true;
  final certificateName = TextEditingController();
  final certificateOrganization = TextEditingController();
  DateTime? certificateIssueDate;
  DateTime? certificateExpiryDate;
  DateTime? issueDate;
  bool busy = false;
  String? message;
  bool get editable => request == null || request!['status'] == 0;
  bool get canSubmit {
    final active = documents.map((d) => d['documentType']).toSet();
    return requiredTypes.every(
          (t) => files.containsKey(t) || active.contains(t),
        ) &&
        (type != 2 ||
            request != null ||
            (createNewCertificate
                ? certificateName.text.trim().isNotEmpty
                : certificateId != null)) &&
        (!files.containsKey(5) || issueDate != null);
  }

  List<int> get requiredTypes => type == 1 ? [1, 2, 3] : [type == 2 ? 4 : 5];
  List<Map<String, dynamic>> get documents =>
      (request?['documents'] as List? ?? []).cast<Map<String, dynamic>>();
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  @override
  void dispose() {
    certificateName.dispose();
    certificateOrganization.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (!widget.user.hasRole('caregiver')) return;
    profile =
        await (widget.profileLoader?.call() ?? ProfileService().profile());
    if (widget.requestId != null) {
      request = await widget.service.detail(widget.requestId!);
      type = request!['requestType'] as int;
      certificateId = request!['caregiverCertificateId'] as String?;
    }
  }

  Future<void> pick(int documentType) async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: 'Tài liệu xác minh',
            extensions: documentType >= 4
                ? ['jpg', 'jpeg', 'png', 'pdf']
                : ['jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final error = validateVerificationFile(
        file.name,
        await file.length(),
        documentType,
      );
      if (error != null) {
        if (mounted) setState(() => message = error);
        return;
      }
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last.toLowerCase();
      if (mounted) {
        setState(() {
          files[documentType] = ApiFile(
            bytes: bytes,
            filename: file.name,
            mimeType: ext == 'pdf'
                ? 'application/pdf'
                : ext == 'png'
                ? 'image/png'
                : 'image/jpeg',
          );
          message = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => message = 'Không thể đọc file đã chọn.');
    }
  }

  Future<void> submit() async {
    if (busy) return;
    final active = documents.map((d) => d['documentType']).toSet();
    if (requiredTypes.any(
          (t) => !files.containsKey(t) && !active.contains(t),
        ) ||
        (type == 2 &&
            request == null &&
            (createNewCertificate
                ? certificateName.text.trim().isEmpty ||
                      certificateName.text.trim().length > 200 ||
                      certificateOrganization.text.trim().length > 200 ||
                      (certificateIssueDate != null &&
                          certificateIssueDate!.isAfter(DateTime.now())) ||
                      (certificateExpiryDate != null &&
                          certificateExpiryDate!.isBefore(
                            DateUtils.dateOnly(DateTime.now()),
                          )) ||
                      (certificateIssueDate != null &&
                          certificateExpiryDate != null &&
                          certificateExpiryDate!.isBefore(
                            certificateIssueDate!,
                          ))
                : certificateId == null)) ||
        (files.containsKey(5) && issueDate == null)) {
      setState(
        () => message =
            'Vui lòng chọn đủ tài liệu, chứng chỉ và ngày cấp bắt buộc.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final current = await AuthService().restoreUser();
      if (current == null ||
          !current.hasRole('caregiver') ||
          current.id != widget.user.id) {
        throw const ApiException(
          'Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại.',
        );
      }
      request ??= await widget.service.draft(
        type,
        type == 2 && !createNewCertificate ? certificateId : null,
        name: type == 2 && createNewCertificate
            ? certificateName.text.trim()
            : null,
        issuingOrganization: type == 2 && createNewCertificate
            ? certificateOrganization.text.trim()
            : null,
        issueDate: type == 2 && createNewCertificate
            ? certificateIssueDate
            : null,
        expiryDate: type == 2 && createNewCertificate
            ? certificateExpiryDate
            : null,
      );
      final id = request!['id'] as String;
      for (final entry in files.entries.toList()) {
        await widget.service.upload(
          id,
          entry.key,
          entry.value,
          entry.key == 5 ? issueDate : null,
        );
        files.remove(entry.key);
      }
      request = await widget.service.detail(id);
      await widget.service.submit(id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã gửi yêu cầu xác minh.')));
      Navigator.of(context).pop();
    } catch (e) {
      // Preserve the draft ID after partial failure so retry never creates another request.
      if (request != null) {
        try {
          request = await widget.service.detail(request!['id'] as String);
        } catch (_) {}
      }
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> captureFace() async {
    if (busy || !editable || type != 1) return;
    final photo = await showDialog<ApiFile>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          FaceCaptureDialog(cameraFactory: widget.faceCameraFactory),
    );
    if (!mounted || photo == null) return;
    final error = validateVerificationFile(
      photo.filename,
      photo.bytes.length,
      facePortraitDocumentType,
    );
    setState(() {
      message = error;
      if (error == null) files[facePortraitDocumentType] = photo;
    });
  }

  Future<void> removeFace() async {
    if (busy) return;
    if (files.containsKey(facePortraitDocumentType)) {
      setState(() => files.remove(facePortraitDocumentType));
      return;
    }
    final saved = documents
        .where((d) => d['documentType'] == facePortraitDocumentType)
        .firstOrNull;
    if (saved == null || request == null) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await widget.service.deleteDocument(
        request!['id'] as String,
        saved['id'] as String,
      );
      request = await widget.service.detail(request!['id'] as String);
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> viewDocument(Map<String, dynamic> document) async {
    try {
      final url = await widget.service.readUrl(
        request!['id'] as String,
        document['id'] as String,
      );
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw const ApiException('Không mở được tài liệu.');
      }
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.user.hasRole('caregiver')) {
      return const Scaffold(
        body: Center(child: Text('Bạn không có quyền truy cập Verification.')),
      );
    }
    return PopScope(
      canPop: !busy,
      child: CareNestSiteFrame(
        backgroundColor: CareNestColors.mist,
        trailing: CareNestAccountTrigger(user: widget.user),
        onBack: busy ? null : () => Navigator.of(context).maybePop(),
        body: FutureBuilder<void>(
          future: loading,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _Error(
                message: '${snapshot.error}',
                retry: () => setState(() => loading = load()),
              );
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 960;
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 40 : 16,
                          wide ? 36 : 24,
                          wide ? 40 : 16,
                          48,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  widget.requestId == null
                                      ? 'Yêu cầu xác minh mới'
                                      : 'Chi tiết yêu cầu xác minh',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: CareNestColors.ink,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                const SizedBox(height: 24),
                                if (wide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 304,
                                        child: VerificationProfileCard(
                                          user: widget.user,
                                          profile: profile,
                                        ),
                                      ),
                                      const SizedBox(width: 32),
                                      Expanded(child: _form(compact: false)),
                                    ],
                                  )
                                else
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      VerificationProfileCard(
                                        user: widget.user,
                                        profile: profile,
                                        compact: true,
                                      ),
                                      const SizedBox(height: 20),
                                      _form(
                                        compact: constraints.maxWidth < 600,
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const CareNestSiteFooter(),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _form({required bool compact}) => VerificationSurface(
    key: const ValueKey('verification-form-card'),
    padding: EdgeInsets.all(compact ? 20 : 32),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in [1, 3, 2])
              ChoiceChip(
                key: ValueKey('verification-tab-$id'),
                showCheckmark: false,
                label: Text(verificationTypes[id]!),
                selected: type == id,
                selectedColor: CareNestColors.mist,
                backgroundColor: Colors.white,
                disabledColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: type == id ? FontWeight.w700 : FontWeight.w400,
                  color: type == id
                      ? CareNestColors.forest
                      : CareNestColors.ink,
                ),
                shape: const StadiumBorder(),
                side: BorderSide(
                  color: type == id
                      ? CareNestColors.forest.withValues(alpha: .4)
                      : CareNestColors.border,
                ),
                onSelected: request == null && !busy
                    ? (_) => setState(() {
                        type = id;
                        files.clear();
                        issueDate = null;
                        message = null;
                      })
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 28),
        if (request != null) ...[_requestSummary(), const SizedBox(height: 22)],
        if (type == 2) ...[_certificateSection(), const SizedBox(height: 22)],
        if (editable) ...[
          _uploadSection(),
          const SizedBox(height: 22),
          if (type == 1) ...[_faceSection(), const SizedBox(height: 22)],
          if (type == 3) _issueDateSection() else _documentGuidance(),
        ],
        if (documents.isNotEmpty) ...[
          const SizedBox(height: 22),
          _uploadedDocuments(),
        ],
        if (message != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CareNestColors.danger.withValues(alpha: .06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              message!,
              style: const TextStyle(
                fontSize: 13,
                color: CareNestColors.danger,
              ),
            ),
          ),
        ],
        if (editable) ...[
          const SizedBox(height: 30),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: compact ? double.infinity : null,
              child: FilledButton(
                key: const ValueKey('verification-submit'),
                style: FilledButton.styleFrom(
                  backgroundColor: CareNestColors.forest,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: CareNestColors.forest.withValues(
                    alpha: .12,
                  ),
                  disabledForegroundColor: CareNestColors.forest.withValues(
                    alpha: .55,
                  ),
                  minimumSize: const Size(240, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                onPressed: busy || !canSubmit ? null : submit,
                child: busy
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Đang gửi…'),
                        ],
                      )
                    : Text(
                        'Gửi yêu cầu ${verificationTypes[type]!.toLowerCase()}',
                        textAlign: TextAlign.center,
                      ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _requestSummary() => VerificationFormSection(
    title: 'Thông tin yêu cầu',
    icon: Icons.fact_check_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        statusBadge(request!['status']),
        const SizedBox(height: 14),
        Wrap(
          spacing: 28,
          runSpacing: 8,
          children: [
            Text(
              'Ngày tạo: ${verificationDate(request!['createdAt'])}',
              style: const TextStyle(fontSize: 13),
            ),
            Text(
              'Ngày duyệt: ${verificationDate(request!['reviewedAt'])}',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Người duyệt: ${request!['reviewerName'] ?? '—'}',
          style: const TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 8),
        Text(
          'Phản hồi: ${request!['rejectionReason'] ?? 'Chưa có'}',
          style: const TextStyle(fontSize: 13, color: CareNestColors.ink),
        ),
      ],
    ),
  );

  Widget _faceSection() {
    final photo = files[facePortraitDocumentType];
    final saved = documents
        .where((d) => d['documentType'] == facePortraitDocumentType)
        .firstOrNull;
    return VerificationFormSection(
      key: const ValueKey('verification-face-section'),
      title: 'Chụp ảnh khuôn mặt (tùy chọn)',
      icon: Icons.face_outlined,
      description: 'Chụp chính diện, đủ ánh sáng. Ảnh được gửi kèm hồ sơ để kiểm duyệt viên xem xét; bạn có thể bỏ qua mục này.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final preview = Container(
            width: 104,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CareNestColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? const Icon(
                    Icons.face_retouching_natural,
                    size: 40,
                    color: CareNestColors.leaf,
                  )
                : Image.memory(
                    Uint8List.fromList(photo.bytes),
                    fit: BoxFit.cover,
                    semanticLabel: 'Ảnh khuôn mặt đã chọn',
                  ),
          );
          final actions = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                photo != null
                    ? 'Ảnh đã sẵn sàng để gửi'
                    : saved != null
                    ? 'Đã có ảnh khuôn mặt trong bản nháp'
                    : 'Thêm ảnh khuôn mặt của bạn',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CareNestColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ảnh JPG/PNG, tối đa 5 MB.',
                style: TextStyle(fontSize: 12, color: CareNestColors.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('verification-open-face-camera'),
                    style: OutlinedButton.styleFrom(
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    onPressed: busy ? null : captureFace,
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(
                      photo == null && saved == null ? 'Mở camera' : 'Chụp lại',
                    ),
                  ),
                  if (photo == null && saved != null)
                    TextButton(
                      onPressed: busy ? null : () => viewDocument(saved),
                      child: const Text('Xem ảnh'),
                    ),
                  if (photo != null || saved != null)
                    TextButton(
                      onPressed: busy ? null : removeFace,
                      child: const Text('Bỏ ảnh'),
                    ),
                ],
              ),
            ],
          );
          if (constraints.maxWidth < 460) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [preview, const SizedBox(height: 16), actions],
            );
          }
          return Row(
            children: [
              preview,
              const SizedBox(width: 20),
              Expanded(child: actions),
            ],
          );
        },
      ),
    );
  }

  Widget _certificateSection() {
    final certificates = (profile['certificates'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((certificate) => certificate['verificationStatus'] != 1)
        .toList();
    return VerificationFormSection(
      title: 'Thông tin chứng chỉ',
      icon: Icons.workspace_premium_outlined,
      child: request != null
          ? Text('Chứng chỉ: ${request!['certificateName'] ?? '—'}')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Tạo chứng chỉ mới'),
                      selected: createNewCertificate,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => createNewCertificate = true),
                    ),
                    if (certificates.isNotEmpty)
                      ChoiceChip(
                        label: const Text('Chứng chỉ đã khai trong hồ sơ'),
                        selected: !createNewCertificate,
                        onSelected: busy
                            ? null
                            : (_) =>
                                  setState(() => createNewCertificate = false),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (createNewCertificate) ...[
                  TextField(
                    key: const ValueKey('certificate-name'),
                    controller: certificateName,
                    enabled: !busy,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Tên chứng chỉ/bằng cấp *',
                      fillColor: Colors.white,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('certificate-organization'),
                    controller: certificateOrganization,
                    enabled: !busy,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Đơn vị cấp (nếu có)',
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => _pickCertificateDate(true),
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          certificateIssueDate == null
                              ? 'Chọn ngày cấp'
                              : 'Ngày cấp: ${_certificateDateLabel(certificateIssueDate!)}',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => _pickCertificateDate(false),
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          certificateExpiryDate == null
                              ? 'Chọn ngày hết hạn (nếu có)'
                              : 'Hết hạn: ${_certificateDateLabel(certificateExpiryDate!)}',
                        ),
                      ),
                      if (certificateExpiryDate != null)
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(
                                  () => certificateExpiryDate = null,
                                ),
                          child: const Text('Bỏ ngày hết hạn'),
                        ),
                    ],
                  ),
                ] else
                  DropdownButtonFormField<String>(
                    key: const ValueKey('existing-certificate'),
                    initialValue: certificateId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Chứng chỉ trong hồ sơ *',
                      fillColor: Colors.white,
                    ),
                    items: certificates
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['id'] as String,
                            child: Text(
                              c['name'] as String,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: busy
                        ? null
                        : (value) => setState(() => certificateId = value),
                  ),
              ],
            ),
    );
  }

  Future<void> _pickCertificateDate(bool isIssueDate) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: isIssueDate
          ? certificateIssueDate ?? today
          : certificateExpiryDate ?? today,
      firstDate: DateTime(1900),
      lastDate: isIssueDate ? today : DateTime(today.year + 50),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isIssueDate) {
        certificateIssueDate = picked;
      } else {
        certificateExpiryDate = picked;
      }
    });
  }

  String _certificateDateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _uploadSection() => VerificationFormSection(
    title: 'Tải lên ${verificationTypes[type]!.toLowerCase()}',
    required: true,
    icon: type == 1
        ? Icons.badge_outlined
        : type == 3
        ? Icons.health_and_safety_outlined
        : Icons.workspace_premium_outlined,
    description: type == 1
        ? 'Vui lòng cung cấp ảnh mặt trước, mặt sau và ảnh chụp cùng căn cước công dân. Mỗi mục chọn một ảnh rõ nét.'
        : 'Tải bản chụp rõ nét hoặc file PDF đầy đủ thông tin. Bạn có thể thay file trước khi gửi.',
    child: LayoutBuilder(
      builder: (context, constraints) {
        Widget tile(int id) => VerificationUploadTile(
          key: ValueKey('verification-upload-$id'),
          title: documentTypes[id]!,
          identity: type == 1,
          file: files[id],
          onPick: busy ? null : () => pick(id),
          onRemove: busy ? null : () => setState(() => files.remove(id)),
        );
        if (type == 1 && constraints.maxWidth >= 620) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < requiredTypes.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: tile(requiredTypes[i])),
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < requiredTypes.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              tile(requiredTypes[i]),
            ],
          ],
        );
      },
    ),
  );

  Widget _issueDateSection() => VerificationFormSection(
    title: 'Ngày cấp giấy khám sức khỏe',
    required: true,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('verification-issue-date'),
        borderRadius: BorderRadius.circular(14),
        onTap: busy
            ? null
            : () async {
                final today = DateTime.now();
                final date = await showDatePicker(
                  context: context,
                  initialDate: issueDate ?? today,
                  firstDate: DateTime(today.year - 1, today.month, today.day),
                  lastDate: today,
                );
                if (mounted && date != null) setState(() => issueDate = date);
              },
        child: InputDecorator(
          decoration: InputDecoration(
            enabled: !busy,
            fillColor: Colors.transparent,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: CareNestColors.border),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  issueDate == null
                      ? 'dd/mm/yyyy'
                      : verificationDate(issueDate!.toIso8601String()),
                  style: TextStyle(
                    fontSize: 13,
                    color: issueDate == null
                        ? CareNestColors.muted
                        : CareNestColors.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.calendar_today_outlined,
                size: 17,
                color: CareNestColors.forest,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _documentGuidance() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.info_outline_rounded,
        size: 17,
        color: CareNestColors.muted,
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          type == 1
              ? 'Hãy kiểm tra đủ 3 ảnh và bảo đảm thông tin trên căn cước dễ đọc trước khi gửi.'
              : 'Tên và thông tin trên tài liệu cần trùng với chứng chỉ đã chọn trong hồ sơ của bạn.',
          style: const TextStyle(
            fontSize: 12,
            color: CareNestColors.muted,
            height: 1.5,
          ),
        ),
      ),
    ],
  );

  Widget _uploadedDocuments() => VerificationFormSection(
    title: 'Tài liệu đã tải',
    icon: Icons.attach_file_rounded,
    child: Column(
      children: [
        for (var i = 0; i < documents.length; i++) ...[
          if (i > 0) const Divider(height: 24, color: CareNestColors.border),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.description_outlined,
                  size: 21,
                  color: CareNestColors.forest,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      documents[i]['fileName'] as String? ?? 'Tài liệu',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: CareNestColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      documentTypes[documents[i]['documentType']] ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (documents[i]['expiryDate'] != null)
                      Text(
                        'Hết hạn: ${verificationDate(documents[i]['expiryDate'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Xem tài liệu',
                onPressed: busy ? null : () => viewDocument(documents[i]),
                icon: const Icon(
                  Icons.open_in_new,
                  size: 18,
                  color: CareNestColors.forest,
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(message),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: retry, child: const Text('Thử lại')),
      ],
    ),
  );
}
