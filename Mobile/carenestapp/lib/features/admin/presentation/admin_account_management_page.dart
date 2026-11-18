import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../moderator/presentation/widgets/moderator_widgets.dart';
import '../data/admin_account_service.dart';
import '../models/admin_account_models.dart';
import 'widgets/admin_full_width_table.dart';

class AdminAccountManagementPage extends StatefulWidget {
  const AdminAccountManagementPage({super.key, this.service});
  final AdminAccountService? service;

  @override
  State<AdminAccountManagementPage> createState() =>
      _AdminAccountManagementPageState();
}

class _AdminAccountManagementPageState
    extends State<AdminAccountManagementPage> {
  late final AdminAccountService _service =
      widget.service ?? AdminAccountService();
  final _searchController = TextEditingController();
  AdminAccountPage? _result;
  String? _role;
  int? _status;
  var _includeDeleted = false;
  var _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getAccounts(
        role: _role,
        status: _status,
        search: _searchController.text,
        includeDeleted: _includeDeleted,
        page: page,
      );
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể tải danh sách tài khoản.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? CareNestColors.danger : CareNestColors.forest,
      ),
    );
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String success,
  ) async {
    try {
      await action();
      if (!mounted) return;
      _notify(success);
      await _load(page: _result?.page ?? 1);
    } on ApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    } catch (_) {
      if (mounted) _notify('Không thể hoàn tất thao tác.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _result == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 120),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _result == null) {
      return ModeratorErrorPanel(message: _error!, onRetry: _load);
    }

    final result = _result!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeratorPageHeader(
          title: 'Quản lý',
          highlight: 'tài khoản',
          subtitle:
              'Theo dõi trạng thái, vai trò và quyền truy cập của người dùng.',
          actionLabel: 'Tạo tài khoản',
          actionIcon: Icons.person_add_alt_1_rounded,
          onAction: _loading ? () {} : () => _showAccountForm(),
        ),
        const SizedBox(height: 24),
        _buildFilters(),
        const SizedBox(height: 18),
        ModeratorPanel(
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 17, 16, 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.manage_accounts_outlined,
                      color: CareNestColors.forest,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Danh sách tài khoản',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${result.totalCount} tài khoản',
                      style: const TextStyle(color: CareNestColors.muted),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              _buildTable(result),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                child: ModeratorPagination(
                  page: result.page,
                  totalPages: result.totalPages,
                  onPageChanged: _loading
                      ? (_) {}
                      : (page) => _load(page: page),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() => ModeratorPanel(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final search = TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: const InputDecoration(
            hintText: 'Tìm theo tên, email hoặc số điện thoại...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        );
        final filters = [
          _dropdown<String?>(
            value: _role,
            hint: 'Tất cả role',
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Tất cả role'),
              ),
              ..._roles.map(
                (role) => DropdownMenuItem<String?>(
                  value: role,
                  child: Text(_roleLabel(role)),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _role = value),
          ),
          _dropdown<int?>(
            value: _status,
            hint: 'Tất cả trạng thái',
            items: const [
              DropdownMenuItem<int?>(
                value: null,
                child: Text('Tất cả trạng thái'),
              ),
              DropdownMenuItem<int?>(value: 1, child: Text('Đang hoạt động')),
              DropdownMenuItem<int?>(value: 2, child: Text('Tạm ngừng')),
              DropdownMenuItem<int?>(value: 3, child: Text('Chờ xác thực')),
              DropdownMenuItem<int?>(value: 4, child: Text('Bị khóa')),
            ],
            onChanged: (value) => setState(() => _status = value),
          ),
        ];
        final action = FilledButton.icon(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.search_rounded, size: 19),
          label: const Text('Tìm kiếm'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 20),
          ),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 12),
              ...filters.expand(
                (filter) => [filter, const SizedBox(height: 12)],
              ),
              FilterChip(
                label: const Text('Bao gồm tài khoản đã xóa'),
                selected: _includeDeleted,
                onSelected: (value) => setState(() => _includeDeleted = value),
              ),
              const SizedBox(height: 14),
              action,
            ],
          );
        }
        return Row(
          children: [
            Expanded(flex: 3, child: search),
            const SizedBox(width: 12),
            SizedBox(width: 175, child: filters[0]),
            const SizedBox(width: 12),
            SizedBox(width: 185, child: filters[1]),
            const SizedBox(width: 12),
            Tooltip(
              message: 'Bao gồm tài khoản đã xóa mềm',
              child: FilterChip(
                label: const Text('Đã xóa'),
                selected: _includeDeleted,
                onSelected: (value) => setState(() => _includeDeleted = value),
              ),
            ),
            const SizedBox(width: 12),
            action,
          ],
        );
      },
    ),
  );

  Widget _dropdown<T>({
    required T value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    hint: Text(hint),
    items: items,
    onChanged: onChanged,
  );

  Widget _buildTable(AdminAccountPage result) {
    if (result.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 54, horizontal: 20),
        child: Center(
          child: Text(
            'Không tìm thấy tài khoản phù hợp.',
            style: TextStyle(color: CareNestColors.muted),
          ),
        ),
      );
    }
    return AdminFullWidthTable(
      table: DataTable(
        columnSpacing: 26,
        horizontalMargin: 20,
        headingRowColor: WidgetStatePropertyAll(
          CareNestColors.mist.withValues(alpha: 0.7),
        ),
        headingTextStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        columns: const [
          DataColumn(label: Text('NGƯỜI DÙNG')),
          DataColumn(label: Text('VAI TRÒ')),
          DataColumn(label: Text('TRẠNG THÁI')),
          DataColumn(label: Text('XÁC THỰC')),
          DataColumn(label: Text('TẠO LÚC')),
          DataColumn(label: Text('ĐĂNG NHẬP CUỐI')),
          DataColumn(label: Text('THAO TÁC')),
        ],
        rows: result.items.map(_accountRow).toList(),
      ),
    );
  }

  DataRow _accountRow(AdminAccount account) => DataRow(
    cells: [
      DataCell(
        SizedBox(
          width: 205,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                account.fullName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                account.email,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: CareNestColors.muted,
                ),
              ),
            ],
          ),
        ),
        onTap: () => _showDetails(account),
      ),
      DataCell(_roleChip(account.role)),
      DataCell(_statusChip(account)),
      DataCell(
        Icon(
          account.emailConfirmed
              ? Icons.verified_rounded
              : Icons.mark_email_unread_outlined,
          color: account.emailConfirmed
              ? CareNestColors.forest
              : CareNestColors.peach,
          size: 20,
        ),
      ),
      DataCell(Text(_date(account.createdAt))),
      DataCell(Text(_date(account.lastLoginAt))),
      DataCell(
        PopupMenuButton<String>(
          tooltip: 'Thao tác',
          onSelected: (action) => _handleAction(action, account),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'view',
              child: _MenuItem(Icons.visibility_outlined, 'Xem chi tiết'),
            ),
            if (!account.isDeleted) ...[
              const PopupMenuItem(
                value: 'edit',
                child: _MenuItem(Icons.edit_outlined, 'Chỉnh sửa'),
              ),
              const PopupMenuItem(
                value: 'role',
                child: _MenuItem(Icons.manage_accounts_outlined, 'Đổi vai trò'),
              ),
              const PopupMenuItem(
                value: 'status',
                child: _MenuItem(Icons.toggle_on_outlined, 'Đổi trạng thái'),
              ),
              const PopupMenuItem(
                value: 'reset_password',
                child: _MenuItem(Icons.lock_reset_rounded, 'Đặt lại mật khẩu'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'delete',
                child: _MenuItem(
                  Icons.delete_outline_rounded,
                  'Xóa mềm',
                  danger: true,
                ),
              ),
            ] else
              const PopupMenuItem(
                value: 'restore',
                child: _MenuItem(Icons.restore_rounded, 'Khôi phục'),
              ),
          ],
        ),
      ),
    ],
  );

  void _handleAction(String action, AdminAccount account) {
    switch (action) {
      case 'view':
        _showDetails(account);
        return;
      case 'edit':
        _showAccountForm(account);
        return;
      case 'role':
        _showRoleDialog(account);
        return;
      case 'status':
        _showStatusDialog(account);
        return;
      case 'reset_password':
        _showResetPasswordDialog(account);
        return;
      case 'delete':
        _confirmDeactivation(account);
        return;
      case 'restore':
        _confirmRestore(account);
        return;
    }
  }

  Future<void> _showDetails(AdminAccount account) async {
    AdminAccount detail = account;
    try {
      detail = await _service.getAccount(account.id);
    } on ApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chi tiết tài khoản'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Họ và tên', detail.fullName),
              _detailRow('Email', detail.email),
              _detailRow(
                'Số điện thoại',
                detail.phoneNumber ?? 'Chưa cập nhật',
              ),
              _detailRow('Vai trò', _roleLabel(detail.role)),
              _detailRow('Trạng thái', _statusLabel(detail)),
              _detailRow(
                'Email xác thực',
                detail.emailConfirmed ? 'Đã xác thực' : 'Chưa xác thực',
              ),
              _detailRow('Ngày tạo', _date(detail.createdAt, withTime: true)),
              _detailRow(
                'Đăng nhập gần nhất',
                _date(detail.lastLoginAt, withTime: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          if (!detail.isDeleted)
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _showAccountForm(detail);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Chỉnh sửa'),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: CareNestColors.muted,
          ),
        ),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Future<void> _showAccountForm([AdminAccount? account]) async {
    final formKey = GlobalKey<FormState>();
    final email = TextEditingController(text: account?.email ?? '');
    final firstName = TextEditingController(text: account?.firstName ?? '');
    final lastName = TextEditingController(text: account?.lastName ?? '');
    final phone = TextEditingController(text: account?.phoneNumber ?? '');
    final password = TextEditingController();
    var role = account?.role == 'Chưa gán role'
        ? _roles.first
        : account?.role ?? _roles.first;
    var saving = false;

    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            account == null ? 'Tạo tài khoản' : 'Chỉnh sửa tài khoản',
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: _requiredEmail,
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) =>
                          constraints.maxWidth < 420
                          ? Column(
                              children: [
                                _nameField(firstName, 'Họ'),
                                const SizedBox(height: 12),
                                _nameField(lastName, 'Tên'),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: _nameField(firstName, 'Họ')),
                                const SizedBox(width: 12),
                                Expanded(child: _nameField(lastName, 'Tên')),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại (không bắt buộc)',
                      ),
                      validator: _phoneValidator,
                    ),
                    if (account == null) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Mật khẩu tạm thời',
                        ),
                        validator: (value) => value == null || value.length < 8
                            ? 'Mật khẩu cần tối thiểu 8 ký tự.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Vai trò'),
                        items: _roles
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(_roleLabel(item)),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (value) =>
                                  setDialogState(() => role = value ?? role),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        if (account == null) {
                          await _service.createAccount({
                            'email': email.text.trim(),
                            'password': password.text,
                            'firstName': firstName.text.trim(),
                            'lastName': lastName.text.trim(),
                            'phoneNumber': phone.text.trim(),
                            'role': role,
                          });
                        } else {
                          await _service.updateAccount(account.id, {
                            'email': email.text.trim(),
                            'firstName': firstName.text.trim(),
                            'lastName': lastName.text.trim(),
                            'phoneNumber': phone.text.trim(),
                          });
                        }
                        if (!context.mounted) return;
                        Navigator.pop(dialogContext);
                        _notify(
                          account == null
                              ? 'Đã tạo tài khoản.'
                              : 'Đã cập nhật tài khoản.',
                        );
                        await _load(page: _result?.page ?? 1);
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          _notify(error.message, error: true);
                        }
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: Text(account == null ? 'Tạo tài khoản' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
    await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    email.dispose();
    firstName.dispose();
    lastName.dispose();
    phone.dispose();
    password.dispose();
  }

  Widget _nameField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: (value) => value == null || value.trim().isEmpty
            ? '$label là bắt buộc.'
            : null,
      );

  Future<void> _showRoleDialog(AdminAccount account) async {
    var role = account.role;
    final reason = TextEditingController();
    await _showReasonDialog(
      title: 'Đổi vai trò',
      content: DropdownButtonFormField<String>(
        initialValue: _roles.contains(role) ? role : _roles.first,
        decoration: const InputDecoration(labelText: 'Vai trò mới'),
        items: _roles
            .map(
              (item) =>
                  DropdownMenuItem(value: item, child: Text(_roleLabel(item))),
            )
            .toList(),
        onChanged: (value) => role = value ?? role,
      ),
      reason: reason,
      submitLabel: 'Đổi vai trò',
      onSubmit: () => _runAction(
        () async => _service.updateRole(account.id, role, reason.text.trim()),
        'Đã thay đổi vai trò và thu hồi các phiên đăng nhập.',
      ),
    );
    reason.dispose();
  }

  Future<void> _showStatusDialog(AdminAccount account) async {
    var status = account.status == 1 ? 2 : 1;
    final reason = TextEditingController();
    await _showReasonDialog(
      title: 'Đổi trạng thái',
      content: DropdownButtonFormField<int>(
        initialValue: status,
        decoration: const InputDecoration(labelText: 'Trạng thái mới'),
        items: const [
          DropdownMenuItem(value: 1, child: Text('Đang hoạt động')),
          DropdownMenuItem(value: 2, child: Text('Tạm ngừng')),
        ],
        onChanged: (value) => status = value ?? status,
      ),
      reason: reason,
      submitLabel: 'Cập nhật trạng thái',
      onSubmit: () => _runAction(
        () async =>
            _service.updateStatus(account.id, status, reason.text.trim()),
        'Đã cập nhật trạng thái tài khoản.',
      ),
    );
    reason.dispose();
  }

  Future<void> _showResetPasswordDialog(AdminAccount account) async {
    final formKey = GlobalKey<FormState>();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final reason = TextEditingController();
    var saving = false;
    var revealPassword = false;

    final route = DialogRoute<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Đặt lại mật khẩu'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tài khoản: ${account.fullName} (${account.email})'),
                    const SizedBox(height: 8),
                    const Text(
                      'Mật khẩu mới sẽ có hiệu lực ngay và các phiên đăng nhập hiện tại sẽ bị thu hồi.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: password,
                      obscureText: !revealPassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu mới',
                        suffixIcon: IconButton(
                          tooltip: revealPassword
                              ? 'Ẩn mật khẩu'
                              : 'Hiện mật khẩu',
                          onPressed: () => setDialogState(
                            () => revealPassword = !revealPassword,
                          ),
                          icon: Icon(
                            revealPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.length < 8
                          ? 'Mật khẩu cần ít nhất 8 ký tự.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmation,
                      obscureText: !revealPassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        labelText: 'Nhập lại mật khẩu',
                      ),
                      validator: (value) => value != password.text
                          ? 'Mật khẩu nhập lại không khớp.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reason,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Lý do đặt lại mật khẩu',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Vui lòng nhập lý do để ghi nhật ký quản trị.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton.icon(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _service.resetPassword(
                          account.id,
                          password.text,
                          reason.text.trim(),
                        );
                        if (!context.mounted) return;
                        Navigator.pop(dialogContext);
                        _notify(
                          'Đã đặt lại mật khẩu và thu hồi phiên đăng nhập.',
                        );
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          _notify(error.message, error: true);
                        }
                        if (context.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              icon: const Icon(Icons.lock_reset_rounded),
              label: const Text('Đặt lại mật khẩu'),
            ),
          ],
        ),
      ),
    );
    await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    password.clear();
    confirmation.clear();
    password.dispose();
    confirmation.dispose();
    reason.dispose();
  }

  Future<void> _showReasonDialog({
    required String title,
    required Widget content,
    required TextEditingController reason,
    required String submitLabel,
    required Future<void> Function() onSubmit,
  }) async {
    final formKey = GlobalKey<FormState>();
    final route = DialogRoute<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 430,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                content,
                const SizedBox(height: 14),
                TextFormField(
                  controller: reason,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Lý do'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Vui lòng nhập lý do.'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext);
              await onSubmit();
            },
            child: Text(submitLabel),
          ),
        ],
      ),
    );
    await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
  }

  Future<void> _confirmDeactivation(AdminAccount account) async {
    final confirmed = await _confirm(
      title: 'Xóa mềm tài khoản?',
      message:
          'Tài khoản ${account.fullName} sẽ không thể đăng nhập. Bạn vẫn có thể khôi phục tài khoản sau này.',
      actionLabel: 'Xóa mềm',
      danger: true,
    );
    if (confirmed) {
      await _runAction(
        () => _service.deactivate(account.id),
        'Đã xóa mềm tài khoản và thu hồi phiên đăng nhập.',
      );
    }
  }

  Future<void> _confirmRestore(AdminAccount account) async {
    final confirmed = await _confirm(
      title: 'Khôi phục tài khoản?',
      message:
          'Tài khoản ${account.fullName} sẽ được đưa trở lại danh sách hoạt động theo trạng thái trước đó.',
      actionLabel: 'Khôi phục',
    );
    if (confirmed) {
      await _runAction(
        () async => _service.restore(account.id),
        'Đã khôi phục tài khoản.',
      );
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String actionLabel,
    bool danger = false,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: CareNestColors.danger,
                    )
                  : null,
              onPressed: () => Navigator.pop(context, true),
              child: Text(actionLabel),
            ),
          ],
        ),
      ) ??
      false;
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(this.icon, this.label, {this.danger = false});
  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        icon,
        size: 18,
        color: danger ? CareNestColors.danger : CareNestColors.ink,
      ),
      const SizedBox(width: 10),
      Text(
        label,
        style: TextStyle(color: danger ? CareNestColors.danger : null),
      ),
    ],
  );
}

const _roles = [
  'Family',
  'Caregiver',
  'Moderator',
  'Manager',
  'FinanceStaff',
  'Admin',
];

String _roleLabel(String role) => switch (role) {
  'Family' => 'Gia đình',
  'Caregiver' => 'Người chăm sóc',
  'Moderator' => 'Kiểm duyệt viên',
  'Manager' => 'Quản lý',
  'FinanceStaff' => 'Nhân viên tài chính',
  'Admin' => 'Quản trị viên',
  _ => role,
};

String _statusLabel(AdminAccount account) {
  if (account.isDeleted) return 'Đã xóa';
  return switch (account.status) {
    1 => 'Đang hoạt động',
    2 => 'Tạm ngừng',
    3 => 'Chờ xác thực',
    4 => 'Bị khóa',
    _ => 'Không xác định',
  };
}

Widget _roleChip(String role) => ModeratorStatusChip(
  label: _roleLabel(role),
  color: const Color(0xFF3577A5),
  icon: Icons.badge_outlined,
);

Widget _statusChip(AdminAccount account) {
  final label = _statusLabel(account);
  final color = account.isDeleted
      ? CareNestColors.muted
      : switch (account.status) {
          1 => CareNestColors.forest,
          2 => CareNestColors.peach,
          3 => const Color(0xFF3577A5),
          _ => CareNestColors.danger,
        };
  return ModeratorStatusChip(label: label, color: color);
}

String _date(DateTime? value, {bool withTime = false}) {
  if (value == null) return '---';
  String two(int number) => number.toString().padLeft(2, '0');
  final date = '${two(value.day)}/${two(value.month)}/${value.year}';
  return withTime ? '$date ${two(value.hour)}:${two(value.minute)}' : date;
}

String? _requiredEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
    return 'Email không hợp lệ.';
  }
  return null;
}

String? _phoneValidator(String? value) {
  final text = value?.trim() ?? '';
  if (text.isNotEmpty && !RegExp(r'^\d{10,11}$').hasMatch(text)) {
    return 'Số điện thoại gồm 10-11 chữ số.';
  }
  return null;
}
