import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../contact_requests/data/contact_request_service.dart';
import '../../jobs/models/care_request_models.dart';
import 'create_booking_dialog.dart';
import 'create_direct_hire_booking_dialog.dart';

/// Offers the booking routes that the backend currently permits for this pair.
class CaregiverContractButton extends StatefulWidget {
  const CaregiverContractButton({
    super.key,
    required this.caregiverUserId,
    required this.caregiverName,
  });

  final String caregiverUserId;
  final String caregiverName;

  @override
  State<CaregiverContractButton> createState() =>
      _CaregiverContractButtonState();
}

class _CaregiverContractButtonState extends State<CaregiverContractButton> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening || widget.caregiverUserId.isEmpty) return;
    setState(() => _opening = true);
    try {
      final options = <_BookingOption>[];
      final rawApplications = await ApiClient.shared.request(
        'GET',
        '/bookings/family/approved-applications',
      );
      if (rawApplications is List) {
        for (final raw in rawApplications.whereType<Map>()) {
          final application = Map<String, dynamic>.from(raw);
          final caregiver = application['caregiver'];
          if (caregiver is! Map ||
              caregiver['userId']?.toString() != widget.caregiverUserId) {
            continue;
          }
          final applicationId = application['careApplicationId']?.toString();
          final requestId = application['careRequestId']?.toString();
          if (applicationId == null || requestId == null) continue;
          options.add(
            _BookingOption(
              title:
                  application['careRequestTitle']?.toString() ??
                  'Công việc chăm sóc',
              applicationId: applicationId,
              careRequestId: requestId,
            ),
          );
        }
      }

      var page = 1;
      while (true) {
        final result = await ContactRequestService().list(
          isFamily: true,
          page: page,
          status: 1,
        );
        options.addAll(
          result.items
              .where(
                (item) =>
                    item.isAccepted &&
                    item.caregiver.userId == widget.caregiverUserId,
              )
              .map(
                (item) => _BookingOption(
                  title: 'Thuê trực tiếp',
                  contactRequestId: item.id,
                ),
              ),
        );
        if (page * result.pageSize >= result.total || result.items.isEmpty) {
          break;
        }
        page++;
      }

      if (!mounted) return;
      if (options.isEmpty) {
        _notify(
          'Không còn đơn ứng tuyển hoặc yêu cầu liên hệ hợp lệ để tạo hợp đồng.',
          error: true,
        );
        return;
      }
      final selected = options.length == 1
          ? options.single
          : await showDialog<_BookingOption>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Chọn cách tạo hợp đồng'),
                content: SizedBox(
                  width: 420,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (_, index) {
                      final option = options[index];
                      return ListTile(
                        title: Text(option.title),
                        subtitle: Text(
                          option.contactRequestId == null
                              ? 'Đơn ứng tuyển đã duyệt'
                              : 'Yêu cầu liên hệ đã chấp nhận',
                        ),
                        onTap: () => Navigator.pop(dialogContext, option),
                      );
                    },
                  ),
                ),
              ),
            );
      if (selected == null || !mounted) return;

      final bool? created;
      if (selected.contactRequestId case final contactId?) {
        created = await showDialog<bool>(
          context: context,
          builder: (_) => CreateDirectHireBookingDialog(
            contactRequestId: contactId,
            caregiverName: widget.caregiverName,
          ),
        );
      } else {
        final rawRequest = await ApiClient.shared.request(
          'GET',
          '/care-requests/${selected.careRequestId}',
        );
        if (!mounted) return;
        created = await showDialog<bool>(
          context: context,
          builder: (_) => CreateBookingDialog(
            request: CareRequestItem.fromJson(
              Map<String, dynamic>.from(rawRequest as Map),
            ),
            careApplicationId: selected.applicationId!,
            caregiverName: widget.caregiverName,
          ),
        );
      }
      if (created != true || !mounted) return;
      _notify('Đã gửi hợp đồng. Chờ người chăm sóc xác nhận.');
      await Navigator.of(context).pushNamed('/contracts');
    } on ApiException catch (error) {
      if (mounted) _notify(error.message, error: true);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _notify(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _opening ? null : _open,
    icon: const Icon(Icons.description_outlined, size: 17),
    label: Text(_opening ? 'Đang mở...' : 'Tạo hợp đồng'),
  );
}

class _BookingOption {
  const _BookingOption({
    required this.title,
    this.applicationId,
    this.careRequestId,
    this.contactRequestId,
  });

  final String title;
  final String? applicationId;
  final String? careRequestId;
  final String? contactRequestId;
}
