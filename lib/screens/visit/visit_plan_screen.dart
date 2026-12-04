import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/customer_model.dart';
import '../../models/visit_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/visit_repository.dart';
import '../../widgets/app_date_range_picker_modal.dart';
import '../../widgets/app_reload_button.dart';
import '../../widgets/ui/activity_card.dart';
import '../../widgets/ui/document_list.dart';
import '../../widgets/ui/list_load_failure.dart';
import '../../widgets/ui/recent_highlight.dart';
import '../../widgets/ui/scroll_away_list.dart';

const _kShortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

class VisitPlanScreen extends ConsumerStatefulWidget {
  const VisitPlanScreen({super.key});

  @override
  ConsumerState<VisitPlanScreen> createState() => _VisitPlanScreenState();
}

class _VisitPlanScreenState extends ConsumerState<VisitPlanScreen>
    with ListLoadFailure {
  /// Menandai permintaan terbaru agar balasan lama yang telat tidak menimpa.
  int _fetchSeq = 0;

  /// Data yang terakhir dibuka lewat tombol di kartu.
  int? _lastViewed;

  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime(
    DateTime.now().year,
    DateTime.now().month + 1,
    0,
  );

  String _selectedCabang = 'JAKARTA';
  String _selectedSales = '';
  List<String> _salesList = [];

  bool _onlyBelum = false;
  List<VisitModel> _plans = [];
  bool _isLoading = false;

  final List<String> _cabangOptions = ['JAKARTA', 'JATIM', 'JATENG', 'PUSAT'];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    final isManager = user?.jabatan.toUpperCase() == 'MANAGER';

    if (isManager) {
      _selectedCabang = 'JAKARTA';
      _selectedSales = '';
      _fetchSalesForCabang('JAKARTA');
    } else {
      if (user != null && user.cabang.isNotEmpty) {
        final cab = user.cabang.toUpperCase();
        if (_cabangOptions.contains(cab)) {
          _selectedCabang = cab;
        }
      }
      _selectedSales = user?.nama ?? '';
      _fetchPlans();
    }
  }

  String _formatDisplayDate(DateTime d) {
    final mName = _kShortMonths[d.month - 1];
    return '${d.day} $mName ${d.year}';
  }

  String _formatYmd(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _formatItemDate(String? ymd) {
    if (ymd == null || ymd.trim().isEmpty) return '-';
    final trimmed = ymd.trim();
    try {
      if (trimmed.contains('-')) {
        final clean = trimmed.split('T')[0].split(' ')[0];
        final parts = clean.split('-').map(int.parse).toList();
        if (parts.length >= 3) {
          final day = parts[2];
          final month = parts[1];
          final year = parts[0];
          if (month >= 1 && month <= 12) {
            return '$day ${_kShortMonths[month - 1]} $year';
          }
        }
      }
      final dt = DateTime.tryParse(trimmed);
      if (dt != null) {
        return '${dt.day} ${_kShortMonths[dt.month - 1]} ${dt.year}';
      }
    } catch (_) {}
    return trimmed;
  }

  Future<void> _fetchSalesForCabang(String cabang) async {
    // Balasan untuk cabang sebelumnya tidak boleh dipakai lagi.
    final seq = ++_fetchSeq;
    setState(() {
      _selectedSales = '';
      _salesList = [];
      _isLoading = true;
      loadError = null;
    });

    final List<String> sales;
    try {
      sales = await ref.read(visitRepositoryProvider).getSalesByCabang(cabang);
    } catch (e) {
      if (!mounted || seq != _fetchSeq) return;
      showLoadFailure(
        e,
        keepData: false,
        clear: () {
          _plans = [];
          _isLoading = false;
        },
      );
      return;
    }
    if (!mounted || seq != _fetchSeq) return;

    setState(() {
      _salesList = sales;
      _selectedSales = sales.isNotEmpty ? sales.first : '';
    });
    _fetchPlans();
  }

  /// Tarik untuk muat ulang dan tombol "Coba Lagi".
  Future<void> _refresh() {
    final isManager =
        ref.read(authProvider).user?.jabatan.toUpperCase() == 'MANAGER';
    // Daftar sales gagal dimuat: ulangi dari sana.
    return isManager && _selectedSales.isEmpty
        ? _fetchSalesForCabang(_selectedCabang)
        : _fetchPlans(silent: true);
  }

  Future<void> _fetchPlans({bool silent = false}) async {
    if (!mounted) return;
    final seq = ++_fetchSeq;
    final user = ref.read(authProvider).user;
    final isManager = user?.jabatan.toUpperCase() == 'MANAGER';
    final repo = ref.read(visitRepositoryProvider);

    final targetSales = isManager ? _selectedSales : (user?.nama ?? '');

    if (targetSales.isEmpty) {
      if (mounted) {
        setState(() {
          _plans = [];
          loadError = null;
          _isLoading = false;
        });
      }
      return;
    }

    if (!silent || _plans.isEmpty) setState(() => _isLoading = true);

    final startStr = _formatYmd(_startDate);
    final endStr = _formatYmd(_endDate);

    try {
      final results = await repo.getVisitPlanList(
        cabang: _selectedCabang,
        sales: targetSales,
        startDate: startStr,
        endDate: endStr,
        isManager: isManager,
      );

      if (mounted && seq == _fetchSeq) {
        setState(() {
          _plans = results;
          _isLoading = false;
          loadError = null;
        });
      }
    } catch (e) {
      if (!mounted || seq != _fetchSeq) return;
      showLoadFailure(
        e,
        keepData: silent && !_isLoading,
        clear: () {
          _plans = [];
          _isLoading = false;
        },
      );
    }
  }

  Future<void> _selectDateRange() async {
    final picked = await showAppDateRangePicker(
      context,
      initialStartDate: _startDate,
      initialEndDate: _endDate,
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchPlans();
    }
  }

  Future<void> _handleKirimWA() async {
    final user = ref.read(authProvider).user;
    final isManager = user?.jabatan.toUpperCase() == 'MANAGER';
    final targetSales = isManager ? _selectedSales : (user?.nama ?? '');

    if (targetSales.isEmpty) {
      AppToast.error(context, 'Pilih sales terlebih dahulu');
      return;
    }

    final repo = ref.read(visitRepositoryProvider);
    final waText = await repo.getRekapVisitPlanWA(
      user: targetSales,
      cabang: _selectedCabang,
      startDate: _formatYmd(_startDate),
      endDate: _formatYmd(_endDate),
    );

    if (!mounted) return;

    if (waText == null || waText.trim().isEmpty) {
      AppToast.warning(context, 'Data rekap WhatsApp tidak tersedia');
      return;
    }

    _showWhatsAppOptionModal(waText);
  }

  void _showWhatsAppOptionModal(String text) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kirim lewat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              const SizedBox(height: 8),

              // Tombol WhatsApp Biasa
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text(
                    'WhatsApp',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final uri = Uri.parse(
                      'https://wa.me/?text=${Uri.encodeComponent(text)}',
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),

              // Tombol WhatsApp Business
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF128C7E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.business_center_rounded, size: 18),
                  label: const Text(
                    'WhatsApp Business',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final uri = Uri.parse(
                      'https://wa.me/?text=${Uri.encodeComponent(text)}',
                    );
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),

              // Tombol Batal
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: Color.fromRGBO(15, 23, 42, 0.12),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCabangPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Cabang',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              ..._cabangOptions.map((cab) {
                final isSelected = _selectedCabang == cab;
                return ListTile(
                  title: Text(
                    cab,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w900
                          : FontWeight.w700,
                      color: isSelected
                          ? const Color(0xFF4F46E5)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF4F46E5),
                        )
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    if (_selectedCabang != cab) {
                      setState(() => _selectedCabang = cab);
                      final isManager =
                          ref.read(authProvider).user?.jabatan.toUpperCase() ==
                          'MANAGER';
                      if (isManager) {
                        _fetchSalesForCabang(cab);
                      } else {
                        _fetchPlans();
                      }
                    }
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showSalesPicker() {
    if (_salesList.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Sales',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _salesList.length,
                  separatorBuilder: (ctx, i) =>
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  itemBuilder: (ctx, i) {
                    final salesName = _salesList[i];
                    final isSelected =
                        _selectedSales.toLowerCase() == salesName.toLowerCase();
                    return ListTile(
                      title: Text(
                        salesName,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.w900
                              : FontWeight.w700,
                          color: isSelected
                              ? const Color(0xFF4F46E5)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF4F46E5),
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        if (_selectedSales != salesName) {
                          setState(() => _selectedSales = salesName);
                          _fetchPlans();
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openForm(String route, {Object? extra, int? id}) async {
    final refresh = await context.push<bool>(route, extra: extra);
    if (!mounted) return;
    if (id != null) setState(() => _lastViewed = id);
    if (refresh == true) _fetchPlans(silent: true);
  }

  Widget _buildCard(VisitModel plan) {
    final isDone = plan.realisasi == 'Y';

    return RecentHighlight(
      active: plan.id == _lastViewed,
      child: ActivityCard(
        customer: plan.cusNama,
        date: _formatItemDate(plan.tanggal),
        address: plan.cusAlamat,
        isDone: isDone,
        actions: [
          if (!isDone)
            CardActionChip(
              icon: Icons.directions_run_rounded,
              label: 'Visit',
              color: AppColors.success,
              onTap: () => _openForm(
                '/visit/tambah',
                extra: CustomerModel(
                  kode: plan.cusKode ?? '',
                  nama: plan.cusNama,
                  alamat: plan.cusAlamat,
                ),
                id: plan.id,
              ),
            ),
          CardActionChip(
            icon: Icons.edit_rounded,
            label: 'Edit',
            onTap: () => _openForm(
              isDone ? '/visit/edit' : '/visit-plan/edit',
              extra: plan,
              id: plan.id,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final isManager = user?.jabatan.toUpperCase() == 'MANAGER';

    final filteredPlans = _plans.where((p) {
      if (_onlyBelum) {
        return p.realisasi != 'Y';
      }
      return true;
    }).toList();

    final displayedSalesName = isManager
        ? (_selectedSales.isNotEmpty ? _selectedSales : 'Pilih Sales')
        : (user?.nama ?? '');

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: ResponsiveHelper.contentWidth(context),
          child: Column(
            children: [
              Expanded(
                child: ScrollAwayList(
                  // 1. TOP HEADER PERSIS SCREENSHOT IMAGE 1
                  pinned: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        // Tombol Back Kiri
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/');
                            }
                          },
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color.fromRGBO(15, 23, 42, 0.08),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromRGBO(15, 23, 42, 0.03),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              size: 26,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                        ),

                        // Judul & Subjudul Tengah
                        Expanded(
                          child: Column(
                            children: const [
                              Text(
                                'Visit Plan',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Rekap rencana kunjungan',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Tombol Aksi Kanan: Kirim WA + Reload
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: 'Kirim Rekap WA',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _handleKirimWA,
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF22C55E),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color.fromRGBO(
                                          34,
                                          197,
                                          94,
                                          0.25,
                                        ),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.call_outlined,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppReloadButton(
                              onTap: _fetchPlans,
                              isLoading: _isLoading,
                              tooltip: 'Segarkan data',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  header: [
                    const SizedBox(height: 4),
                    // 2. FILTER CARD CONTAINER PERSIS SCREENSHOT IMAGE 1
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color.fromRGBO(15, 23, 42, 0.08),
                            width: 1,
                          ),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Baris 1: CABANG & SALES Side-by-Side
                            Row(
                              children: [
                                // Kolom CABANG
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'CABANG',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF64748B),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: isManager
                                            ? _showCabangPicker
                                            : null,
                                        child: Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: const Color.fromRGBO(
                                                15,
                                                23,
                                                42,
                                                0.06,
                                              ),
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          alignment: Alignment.centerLeft,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _selectedCabang,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                              ),
                                              if (isManager)
                                                const Icon(
                                                  Icons.arrow_drop_down_rounded,
                                                  color: Color(0xFF64748B),
                                                  size: 20,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Kolom SALES
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'SALES',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF64748B),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: isManager
                                            ? _showSalesPicker
                                            : null,
                                        child: Container(
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: const Color.fromRGBO(
                                                15,
                                                23,
                                                42,
                                                0.06,
                                              ),
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          alignment: Alignment.centerLeft,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  displayedSalesName,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (isManager)
                                                const Icon(
                                                  Icons.arrow_drop_down_rounded,
                                                  color: Color(0xFF64748B),
                                                  size: 20,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Baris 2: RENTANG TANGGAL
                            const Text(
                              'RENTANG TANGGAL',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF64748B),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _selectDateRange,
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color.fromRGBO(
                                      15,
                                      23,
                                      42,
                                      0.06,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _formatDisplayDate(_startDate),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: Color(0xFF64748B),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _formatDisplayDate(_endDate),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 3. SUB-FILTER ROW ([ ] Belum & Menampilkan: X data)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Checkbox Kapsul [ ] Belum
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                setState(() => _onlyBelum = !_onlyBelum),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _onlyBelum
                                    ? const Color(
                                        0xFF4F46E5,
                                      ).withValues(alpha: 0.08)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _onlyBelum
                                      ? const Color(0xFF4F46E5)
                                      : const Color.fromRGBO(15, 23, 42, 0.12),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: _onlyBelum
                                          ? const Color(0xFF4F46E5)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: _onlyBelum
                                            ? const Color(0xFF4F46E5)
                                            : const Color(0xFF94A3B8),
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: _onlyBelum
                                        ? const Icon(
                                            Icons.check,
                                            size: 11,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Belum',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: _onlyBelum
                                          ? const Color(0xFF4F46E5)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Teks Menampilkan: X data
                          Flexible(
                            child: Text(
                              _isLoading
                                  ? 'Memuat data...'
                                  : 'Menampilkan: ${filteredPlans.length} data',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  isLoading: _isLoading,
                  error: loadError,
                  isEmpty: filteredPlans.isEmpty,
                  emptyText: 'Data visit plan tidak ditemukan.',
                  sliver: ResponsiveCardSliver(
                    itemCount: filteredPlans.length,
                    horizontalPadding: 16,
                    itemBuilder: (context, index) =>
                        _buildCard(filteredPlans[index]),
                  ),
                  onRefresh: () => _refresh(),
                ),
              ),
              // 5. BOTTOM FIXED ACTION BAR (Jika Bukan Manager)
              if (!isManager)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color.fromRGBO(15, 23, 42, 0.08)),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () async {
                        final refresh = await context.push<bool>(
                          '/visit-plan/tambah',
                        );
                        if (refresh == true) _fetchPlans(silent: true);
                      },
                      child: const Text(
                        '+ Tambah',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
