import 'package:flutter/material.dart';

import '../../../../shared/widgets/carenest_account_trigger.dart';
import '../../../../shared/widgets/site_chrome.dart';
import '../../data/profile_service.dart';
import '../../../subscription/data/subscription_platform.dart';

class MyPackagesScreen extends StatefulWidget {
  final ProfileService? profileService;

  const MyPackagesScreen({super.key, this.profileService});

  @override
  State<MyPackagesScreen> createState() => _MyPackagesScreenState();
}

class _MyPackagesScreenState extends State<MyPackagesScreen> {
  late final ProfileService _profileService;

  bool _isLoading = true;
  Map<String, dynamic>? _currentSubscription;
  List<Map<String, dynamic>> _plans = [];
  List<Map<String, dynamic>> _transactions = [];

  String _formatCurrency(num value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  String _formatDate(String? isoString, {bool includeTime = false}) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final parsed = DateTime.parse(isoString).toLocal();
      final day = parsed.day.toString().padLeft(2, '0');
      final month = parsed.month.toString().padLeft(2, '0');
      final year = parsed.year.toString();
      if (!includeTime) {
        return '$day/$month/$year';
      }
      final hour = parsed.hour.toString().padLeft(2, '0');
      final minute = parsed.minute.toString().padLeft(2, '0');
      return '$day/$month/$year $hour:$minute';
    } catch (_) {
      return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _loadSubscriptionData();
  }

  Future<void> _loadSubscriptionData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _profileService.getCurrentSubscription(),
        _profileService.getSubscriptionPlans(),
        _profileService.getSubscriptionTransactions(),
      ]);

      if (mounted) {
        setState(() {
          _currentSubscription = results[0] as Map<String, dynamic>?;
          _plans = results[1] as List<Map<String, dynamic>>;
          _transactions = results[2] as List<Map<String, dynamic>>;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF006A4E);

    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F3), // Nền ấm nhạt tương tự web
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(
          CareNestSiteHeader.preferredHeight(context),
        ),
        child: CareNestSiteHeader(
          onBack: () => Navigator.of(context).maybePop(),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: primaryGreen),
                tooltip: 'Tải lại',
                onPressed: _loadSubscriptionData,
              ),
              const CareNestSessionAccountTrigger(),
            ],
          ),
          mobileTrailing: const CareNestSessionAccountTrigger(),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryGreen),
              ),
            )
          : RefreshIndicator(
              color: primaryGreen,
              onRefresh: _loadSubscriptionData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 600) {
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 6, child: _buildHeaderBanner()),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 5,
                                  child: _buildCurrentPackageCard(),
                                ),
                              ],
                            ),
                          );
                        } else {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeaderBanner(),
                              const SizedBox(height: 16),
                              _buildCurrentPackageCard(),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 24),

                    // Section "BẢNG GÓI"
                    if (!isPlayConsumptionOnly) ...[
                      _buildPlansSection(),
                      const SizedBox(height: 24),
                    ],

                    // Section "LỊCH SỬ THANH TOÁN"
                    _buildTransactionHistorySection(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  /// Banner giới thiệu các gói dành cho gia đình chuẩn trắng - xanh CareNest
  Widget _buildHeaderBanner() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF7ED), // Nhẹ nhàng cam ấm / vàng nhạt từ ảnh web
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFED7AA), width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Các gói dành cho gia đình',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPlayConsumptionOnly
                ? 'Theo dõi gói hiện tại và các quyền lợi của tài khoản.'
                : 'Nâng cấp khi cần nhiều bài đăng hơn, thời gian hiển thị dài hơn và ưu tiên xuất hiện trước hộ lý. Giá và quyền lợi cập nhật theo từng thời điểm trên hệ thống.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  /// Card Gói của bạn (Dark theme card giống ảnh web)
  Widget _buildCurrentPackageCard() {
    final hasActiveSub =
        _currentSubscription != null &&
        (_currentSubscription!['isActive'] == true ||
            _currentSubscription!['status'] == 1);

    final plan = _currentSubscription?['plan'] as Map<String, dynamic>?;
    final planName = hasActiveSub
        ? (plan?['name'] ?? 'Gói nâng cao')
        : 'Gói miễn phí';
    final remainingDays = _currentSubscription?['remainingDays'] ?? 0;
    final endDateStr = _currentSubscription?['endDate'] as String?;

    final formattedEndDate = _formatDate(endDateStr);

    final postLimit =
        plan?['benefits']?['monthlyCareRequestLimit'] ??
        plan?['benefits']?['monthlyJobPostLimit'] ??
        (hasActiveSub ? null : 1);
    final postLimitLabel = postLimit is num
        ? (postLimit == 0 ? 'Không giới hạn' : '$postLimit tin/tháng')
        : 'Theo gói';

    final postDuration =
        plan?['benefits']?['listingDurationDays'] != null &&
            plan!['benefits']['listingDurationDays'] > 0
        ? 'Tối đa ${plan['benefits']['listingDurationDays']} ngày'
        : (hasActiveSub ? 'Theo gói' : 'Tối đa 7 ngày');

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E2927), // Dark slate/green tone
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000), // black with 0.08 opacity
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Eyebrow badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'GÓI CỦA BẠN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Color(0xFF9CA3AF),
                ),
              ),
              if (hasActiveSub)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x3310B981),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF10B981),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    _currentSubscription?['statusLabel'] ?? 'Đang hoạt động',
                    style: const TextStyle(
                      color: Color(0xFF34D399),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Tên gói
          Text(
            planName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),

          // Mô tả / Thời hạn
          Text(
            hasActiveSub
                ? 'Còn $remainingDays ngày${formattedEndDate.isNotEmpty ? ' · Đến ngày $formattedEndDate' : ''}'
                : 'Bạn đang dùng mức mặc định dành cho Gia đình.',
            style: const TextStyle(fontSize: 13, color: Color(0xFFD1D5DB)),
          ),
          const SizedBox(height: 18),

          // Hai ô thông tin nhỏ: HẠN MỨC ĐĂNG TIN & THỜI LƯỢNG MỖI TIN
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0x0DFFFFFF), // 0.05 white
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x1AFFFFFF)), // 0.1 white
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HẠN MỨC ĐĂNG TIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        postLimitLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 32,
                  width: 1,
                  color: const Color(0x26FFFFFF), // 0.15 white
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'THỜI LƯỢNG MỖI TIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        postDuration,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Section BẢNG GÓI
  Widget _buildPlansSection() {
    // Nếu BE chưa trả về hoặc đang rỗng, hiển thị danh sách gói từ _plans
    final displayedPlans = List<Map<String, dynamic>>.from(_plans);

    // Nếu database/BE chưa có gói nào được nạp, hiển thị fallback rỗng hoặc thông báo
    if (displayedPlans.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Center(
          child: Text(
            'Hiện chưa có gói dịch vụ nào trên hệ thống.',
            style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tag "BẢNG GÓI"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEDD5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'BẢNG GÓI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFFC2410C),
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Danh sách thẻ các gói lấy trực tiếp từ BE & DB
        ...displayedPlans.map(_buildPlanCard),
      ],
    );
  }

  /// Thẻ một gói dịch vụ
  Widget _buildPlanCard(Map<String, dynamic> plan) {
    final name = plan['name']?.toString() ?? 'Gói dịch vụ';
    final desc = plan['description']?.toString() ?? '';
    final price = (plan['price'] is num)
        ? (plan['price'] as num).toDouble()
        : 0.0;
    final isFree = price == 0;

    // Kiểm tra xem đây có phải gói hiện tại của user không (khớp Plan Id hoặc Code)
    final currentPlanId = _currentSubscription?['plan']?['id']
        ?.toString()
        .toLowerCase();
    final thisPlanId = plan['id']?.toString().toLowerCase();
    final currentPlanCode = _currentSubscription?['plan']?['code']
        ?.toString()
        .toUpperCase();
    final thisPlanCode = plan['code']?.toString().toUpperCase();

    final isCurrent =
        (_currentSubscription != null &&
            ((currentPlanId != null &&
                    thisPlanId != null &&
                    currentPlanId == thisPlanId) ||
                (currentPlanCode != null &&
                    thisPlanCode != null &&
                    currentPlanCode == thisPlanCode))) ||
        (_currentSubscription == null && isFree);

    // Trích xuất tính năng/quyền lợi động từ BE & DB
    final features = <String>[];
    if (plan['features'] is List) {
      for (final f in plan['features']) {
        if (f is String) {
          if (f.startsWith('{')) {
            // Chuỗi JSON lưu trong cột Features của DB ví dụ: {"contactLimit":5,"featured":false}
            if (f.contains('"contactLimit":')) {
              final match = RegExp(r'"contactLimit"\s*:\s*(\d+)').firstMatch(f);
              if (match != null) {
                features.add('Số lượt liên hệ tối đa: ${match.group(1)} lượt');
              } else {
                features.add('Số lượt liên hệ tối đa theo gói');
              }
            }
            if (f.contains('"featured":true')) {
              features.add('Kèm huy hiệu nổi bật cho bài đăng');
            }
          } else if (f.trim().isNotEmpty) {
            features.add(f.trim());
          }
        }
      }
    }

    // Nếu có trường benefits được map từ BE
    final benefits = plan['benefits'] as Map<String, dynamic>?;
    if (benefits != null) {
      final careLimit =
          benefits['monthlyCareRequestLimit'] ??
          benefits['monthlyJobPostLimit'];
      if (careLimit is num && careLimit > 0) {
        features.add('Đăng tối đa $careLimit bài đăng/tháng');
      }
      final contactLimit = benefits['monthlyContactRequestLimit'];
      if (contactLimit is num) {
        features.add(
          contactLimit == 0
              ? 'Không giới hạn lượt yêu cầu liên hệ'
              : 'Gửi tối đa $contactLimit yêu cầu liên hệ/tháng',
        );
      }
      final durationDays = benefits['listingDurationDays'];
      if (durationDays is num && durationDays > 0) {
        features.add('Thời hạn mỗi bài đăng: $durationDays ngày');
      }
      if (benefits['featuredBadge'] == true &&
          !features.any((item) => item.contains('nổi bật'))) {
        features.add('Huy hiệu bài đăng nổi bật');
      }
      if (benefits['searchPriority'] == true) {
        features.add('Ưu tiên hiển thị khi tìm kiếm');
      }
      if (benefits['canUseRecommendation'] == true ||
          plan['canUseRecommendation'] == true) {
        features.add('Hỗ trợ hệ thống gợi ý hộ lý phù hợp');
      }
    }

    if (features.isEmpty) {
      if (isFree) {
        features.add('Quyền lợi mặc định ở mức cơ bản');
      } else {
        features.add('Đầy đủ quyền lợi nâng cao của gói');
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCurrent ? const Color(0xFF006A4E) : const Color(0xFFE5E7EB),
          width: isCurrent ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag MIỄN PHÍ hoặc NÂNG CẤP
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isFree ? const Color(0xFFF3F4F6) : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isFree ? 'MIỄN PHÍ' : 'NÂNG CAO',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: isFree
                    ? const Color(0xFF6B7280)
                    : const Color(0xFF2563EB),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tên gói
          Text(
            name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              desc,
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
          ],
          const SizedBox(height: 16),

          // Giá tiền
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                isFree ? '0 đ' : '${_formatCurrency(price)} đ',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                isFree ? '/ mặc định' : '/ ${plan['durationDays'] ?? 30} ngày',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'QUYỀN LỢI THEO GÓI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: Color(0xFF9CA3AF),
            ),
          ),
          const SizedBox(height: 10),

          // List features
          ...features.map(
            (feat) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 5, right: 10),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD97706), // Nốt chấm cam đồng bộ web
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      feat,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4B5563),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Nút trạng thái gói
          if (isCurrent)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9), // Xanh lá nhạt dịu
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: const Center(
                child: Text(
                  'Gói hiện tại của bạn',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF006A4E),
                  ),
                ),
              ),
            )
          else
            InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Vui lòng truy cập cổng thanh toán trực tuyến để nâng cấp gói $name.',
                    ),
                    backgroundColor: const Color(0xFF006A4E),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF006A4E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    'Đăng ký gói',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Section LỊCH SỬ THANH TOÁN
  Widget _buildTransactionHistorySection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag GIAO DỊCH
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEDD5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'GIAO DỊCH',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC2410C),
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tiêu đề
          const Text(
            'Lịch sử thanh toán',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Các lần thanh toán thành công, đang chờ hoặc không thành công — giúp bạn đối chiếu khi cần.',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Nội dung lịch sử giao dịch
          if (_transactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Text(
                'Chưa có giao dịch thanh toán gói.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF6B7280)),
              ),
            )
          else
            ..._transactions.map(_buildTransactionItem),
        ],
      ),
    );
  }

  /// Thẻ chi tiết một giao dịch
  Widget _buildTransactionItem(Map<String, dynamic> trans) {
    final amount = (trans['amount'] is num)
        ? (trans['amount'] as num).toDouble()
        : 0.0;
    final statusLabel = trans['statusLabel'] ?? 'Thành công';
    final typeLabel = trans['typeLabel'] ?? 'Thanh toán subscription';
    final createdAtStr = trans['createdAt'] as String?;

    final formattedDate = _formatDate(createdAtStr, includeTime: true);

    final isSuccess =
        trans['status'] == 2 ||
        statusLabel.toLowerCase().contains('thành công');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                if (formattedDate.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${_formatCurrency(amount)} đ',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSuccess
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isSuccess
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
