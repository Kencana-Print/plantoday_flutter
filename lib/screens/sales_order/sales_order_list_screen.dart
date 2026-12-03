import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/format_helper.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/sales_order_model.dart';
import '../../repositories/sales_order_repository.dart';
import '../../widgets/app_date_range_picker_modal.dart';
import '../../widgets/app_reload_button.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/app_card.dart';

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

class SalesOrderListScreen extends ConsumerStatefulWidget {
  const SalesOrderListScreen({super.key});

  @override
  ConsumerState<SalesOrderListScreen> createState() =>
      _SalesOrderListScreenState();
}

class _SalesOrderListScreenState extends ConsumerState<SalesOrderListScreen> {
  final _searchController = TextEditingController();

  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime(
    DateTime.now().year,
    DateTime.now().month + 1,
    0,
  );

  List<SalesOrderListItem> _items = [];
  bool _isLoading = false;
  String _selectedWorkshop = 'ALL';

  static const List<Map<String, String>> _workshopOptions = [
    {'kode': 'ALL', 'nama': 'Semua'},
    {'kode': 'P01', 'nama': 'P01 - PADOKAN'},
    {'kode': 'P02', 'nama': 'P02 - SPANDUK'},
    {'kode': 'P04', 'nama': 'P04 - JERON'},
    {'kode': 'P05', 'nama': 'P05 - MMT'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchList() async {
    setState(() => _isLoading = true);
    final repo = ref.read(salesOrderRepositoryProvider);

    final startStr = DateFormat('yyyy-MM-dd').format(_startDate);
    final endStr = DateFormat('yyyy-MM-dd').format(_endDate);

    final res = await repo.getBrowseList(
      startDate: startStr,
      endDate: endStr,
      workshop: _selectedWorkshop,
      search: _searchController.text.trim(),
    );

    if (mounted) {
      setState(() {
        _items = res;
        _isLoading = false;
      });
    }
  }

  String _formatDate(String ymd) {
    if (ymd.isEmpty) return '-';
    try {
      final dt = DateTime.parse(ymd);
      return '${dt.day} ${_kShortMonths[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return ymd;
    }
  }

  String _formatDisplayDate(DateTime d) =>
      '${d.day} ${_kShortMonths[d.month - 1]} ${d.year}';

  Future<void> _selectDateRange() async {
    final range = await showAppDateRangePicker(
      context,
      initialStartDate: _startDate,
      initialEndDate: _endDate,
    );
    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
      _fetchList();
    }
  }

  // --- ACTIONS ---
  Future<void> _toggleClose(SalesOrderListItem item) async {
    final willClose = !item.isClosed;
    String alasan = '';

    if (willClose) {
      final alasanCtrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Close Sales Order',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: alasanCtrl,
            decoration: const InputDecoration(
              labelText: 'Alasan Close *',
              hintText: 'Contoh: Selesai / Batal customer...',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Close Order'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      alasan = alasanCtrl.text.trim();
    }

    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.toggleClose(
      item.nomor,
      isClose: willClose,
      alasan: alasan,
    );

    if (!mounted) return;
    if (res.success) {
      AppToast.success(context, res.message);
      _fetchList();
    } else {
      AppToast.error(context, res.message);
    }
  }

  Future<void> _requestPin(SalesOrderListItem item) async {
    final alasanController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Pengajuan Perubahan Data (PIN 5)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ajukan izin perubahan untuk SO: ${item.nomor}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanController,
              decoration: const InputDecoration(
                hintText: 'Alasan pengajuan izin ubah data SO...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final alasan = alasanController.text.trim();
              if (alasan.isEmpty) {
                AppToast.warning(context, 'Alasan wajib diisi.');
                return;
              }
              Navigator.pop(ctx);
              final repo = ref.read(salesOrderRepositoryProvider);
              final res = await repo.requestPin(item.nomor, alasan);
              if (!mounted) return;
              if (res.success) {
                AppToast.success(context, 'Pengajuan PIN berhasil dikirim.');
                _fetchList();
              } else {
                AppToast.error(context, res.message);
              }
            },
            child: const Text('Kirim Pengajuan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = ResponsiveHelper.horizontalPadding(
              context,
            );

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: ResponsiveHelper.contentWidth(context),
                ),
                child: Column(
                  children: [
                    // 1. TOP HEADER ALA UI-STYLING
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        12,
                        horizontalPadding,
                        0,
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => context.pop(),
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
                          Expanded(
                            child: Column(
                              children: [
                                const Text(
                                  'Sales Order (SO)',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Periode ${_formatDisplayDate(_startDate)} - ${_formatDisplayDate(_endDate)}',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppReloadButton(
                            onTap: _fetchList,
                            isLoading: _isLoading,
                            tooltip: 'Segarkan data',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. SEARCH & FILTER CARD
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color.fromRGBO(15, 23, 42, 0.08),
                          ),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: Column(
                          children: [
                            // Search Box
                            Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color.fromRGBO(15, 23, 42, 0.06),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search_rounded,
                                    size: 18,
                                    color: Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                      decoration: const InputDecoration(
                                        hintText:
                                            'Cari nomor SO, nama project, customer, sales...',
                                        hintStyle: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                      onSubmitted: (_) => _fetchList(),
                                    ),
                                  ),
                                  if (_searchController.text.isNotEmpty)
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        setState(() {
                                          _searchController.clear();
                                        });
                                        _fetchList();
                                      },
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Date Range Selector Container (Sesuai Standar PlanToday)
                            InkWell(
                              onTap: _selectDateRange,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color.fromRGBO(
                                      15,
                                      23,
                                      42,
                                      0.08,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 18,
                                      color: Color(0xFF4F46E5),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _formatDisplayDate(_startDate),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 14,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        _formatDisplayDate(_endDate),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2FF),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFC7D2FE),
                                        ),
                                      ),
                                      child: Text(
                                        '${_items.length} Data',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF4F46E5),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Filter Workshop Chips
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: _workshopOptions.map((ws) {
                                    final kode = ws['kode']!;
                                    final nama = ws['nama']!;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: _buildFilterTab(
                                        active: _selectedWorkshop == kode,
                                        label: nama,
                                        icon: kode == 'ALL'
                                            ? Icons.factory_outlined
                                            : null,
                                        onTap: () {
                                          if (_selectedWorkshop != kode) {
                                            setState(
                                              () => _selectedWorkshop = kode,
                                            );
                                            _fetchList();
                                          }
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Tombol Lebar Buat Sales Order
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                final refresh = await context.push<bool>(
                                  '/so/tambah',
                                );
                                if (refresh == true) _fetchList();
                              },
                              child: Container(
                                height: 44,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF4F46E5),
                                      Color(0xFF06B6D4),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color.fromRGBO(
                                      255,
                                      255,
                                      255,
                                      0.28,
                                    ),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color.fromRGBO(79, 70, 229, 0.25),
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'Buat SO (Sales Order)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. LIST DATA
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF4F46E5),
                              ),
                            )
                          : _items.isEmpty
                          ? const Center(
                              child: Text(
                                'Tidak ada data Sales Order pada periode ini.',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              color: const Color(0xFF4F46E5),
                              onRefresh: _fetchList,
                              child: ListView.separated(
                                padding: EdgeInsets.symmetric(
                                  horizontal: horizontalPadding,
                                  vertical: 6,
                                ),
                                itemCount: _items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, idx) {
                                  final item = _items[idx];
                                  return _buildSoCard(item);
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterTab({
    required bool active,
    required String label,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEEF2FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? const Color(0xFF4F46E5)
                : const Color.fromRGBO(15, 23, 42, 0.08),
            width: active ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: active
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoCard(SalesOrderListItem item) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () {
        context
            .push('/so/detail/${Uri.encodeComponent(item.nomor)}')
            .then((_) => _fetchList());
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Nomor, Tanggal & Menu aksi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nomor,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tgl: ${_formatDate(item.tanggal)} • Dateline: ${_formatDate(item.dateline)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
                onSelected: (val) {
                  if (val == 'detail') {
                    context
                        .push('/so/detail/${Uri.encodeComponent(item.nomor)}')
                        .then((_) => _fetchList());
                  } else if (val == 'edit') {
                    context
                        .push('/so/edit/${Uri.encodeComponent(item.nomor)}')
                        .then((res) {
                          if (res == true) _fetchList();
                        });
                  } else if (val == 'close') {
                    _toggleClose(item);
                  } else if (val == 'pin') {
                    _requestPin(item);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'detail',
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined, size: 16),
                        SizedBox(width: 8),
                        Text('Detail SO'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 16),
                        SizedBox(width: 8),
                        Text('Edit SO'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'close',
                    child: Row(
                      children: [
                        Icon(
                          item.isClosed ? Icons.lock_open : Icons.lock,
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Text(
                          item.isClosed ? 'Open Transaksi' : 'Close Transaksi',
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'pin',
                    child: Row(
                      children: [
                        Icon(Icons.key, size: 16),
                        SizedBox(width: 8),
                        Text('Ajukan PIN 5 (Edit)'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 16),

          // Detail Pekerjaan & Customer
          Text(
            item.nama,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Customer: ${item.customer.isNotEmpty ? item.customer : '-'}',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ),
              Text(
                'Divisi: ${item.divisi.isNotEmpty ? item.divisi : item.divisiKode.toString()}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sales: ${item.sales.isNotEmpty ? item.sales : '-'} • Cab: ${item.cab}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ),
              if (item.harga != null && item.harga! > 0)
                Text(
                  FormatHelper.currency(item.harga!),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Status & Qty Badges (selaras layout MAP)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              // Qty Badges (SO)
              AppBadge(
                label: 'Order: ${item.pesan}',
                variant: BadgeVariant.neutral,
              ),
              if (item.kirim > 0)
                AppBadge(
                  label: 'Kirim: ${item.kirim}',
                  variant: BadgeVariant.success,
                ),
              if (item.kurang > 0)
                AppBadge(
                  label: 'Kurang: ${item.kurang}',
                  variant: BadgeVariant.danger,
                ),
              // Kepentingan Badge
              AppBadge(
                label: item.kepentingan,
                variant: item.kepentingan.toUpperCase().contains('TOP')
                    ? BadgeVariant.danger
                    : item.kepentingan.toUpperCase().contains('URGENT')
                    ? BadgeVariant.warning
                    : BadgeVariant.primary,
              ),
              // Status Closed / Open
              AppBadge(
                label: item.status.toUpperCase(),
                variant: item.isClosed
                    ? BadgeVariant.danger
                    : BadgeVariant.success,
              ),
              // SPK PPIC
              if (item.hasSpkPpic)
                AppBadge(
                  label: 'PPIC: ${item.spkPpic}',
                  variant: BadgeVariant.primary,
                ),
              // CMO Badge
              if (item.isCmoApproved)
                const AppBadge(label: 'CMO ACC', variant: BadgeVariant.success),
              // Ngedit Badge
              if (item.ngedit.isNotEmpty)
                AppBadge(
                  label: 'PIN: ${item.ngedit}',
                  variant: item.ngedit == 'ACC'
                      ? BadgeVariant.success
                      : item.ngedit == 'WAIT'
                      ? BadgeVariant.warning
                      : BadgeVariant.danger,
                ),
              // MAP Ref
              if (item.map.isNotEmpty)
                AppBadge(
                  label: 'MAP: ${item.map}',
                  variant: BadgeVariant.neutral,
                ),
              // PO Ref
              if (item.po.isNotEmpty)
                AppBadge(
                  label: 'PO: ${item.po}',
                  variant: BadgeVariant.neutral,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
