import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/document_edit_access.dart';
import '../../core/utils/format_helper.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/sales_order_model.dart';
import '../../repositories/sales_order_repository.dart';
import '../../widgets/app_date_range_picker_modal.dart';
import '../../widgets/app_reload_button.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/document_list.dart';
import '../../widgets/ui/scroll_away_list.dart';
import '../../widgets/ui/recent_highlight.dart';
import '../../widgets/ui/list_load_failure.dart';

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

class _SalesOrderListScreenState extends ConsumerState<SalesOrderListScreen>
    with ListLoadFailure {
  final _searchController = TextEditingController();

  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime(
    DateTime.now().year,
    DateTime.now().month + 1,
    0,
  );

  List<SalesOrderListItem> _items = [];

  // Disaring di aplikasi: server sudah mengirim seluruh data periode.
  String _status = 'ALL';
  List<SalesOrderListItem> get _visible => _items
      .where((e) => OpenClosedFilter.matches(_status, isClosed: e.isClosed))
      .toList();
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

  /// Nomor dokumen yang terakhir dibuka, untuk ditandai pada daftar.
  String? _lastViewed;

  void _markViewed(String nomor) {
    if (mounted) setState(() => _lastViewed = nomor);
  }

  /// Menandai permintaan terbaru agar respons lama yang telat tidak menimpa.
  int _fetchSeq = 0;

  /// [silent] memperbarui data tanpa mengganti daftar dengan indikator muat,
  /// sehingga posisi gulir tidak hilang.
  Future<void> _fetchList({bool silent = false}) async {
    if (!mounted) return;
    final seq = ++_fetchSeq;
    if (!silent || _items.isEmpty) setState(() => _isLoading = true);
    final repo = ref.read(salesOrderRepositoryProvider);

    final startStr = DateFormat('yyyy-MM-dd').format(_startDate);
    final endStr = DateFormat('yyyy-MM-dd').format(_endDate);

    try {
      final res = await repo.getBrowseList(
        startDate: startStr,
        endDate: endStr,
        workshop: _selectedWorkshop,
        search: _searchController.text.trim(),
      );

      if (mounted && seq == _fetchSeq) {
        setState(() {
          _items = res;
          _isLoading = false;
          loadError = null;
        });
      }
    } catch (e) {
      if (!mounted || seq != _fetchSeq) return;
      showLoadFailure(
        e,
        // Spinner masih tampil berarti belum ada data sah untuk filter ini.
        keepData: silent && !_isLoading,
        clear: () {
          _items = [];
          _isLoading = false;
        },
      );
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
                child: ScrollAwayList(
                  // 1. TOP HEADER ALA UI-STYLING
                  pinned: Padding(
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
                  header: [
                    const SizedBox(height: 4),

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
                                        filled: false,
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
                                        '${_visible.length} Data',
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

                            // Filter Status Chips
                            Align(
                              alignment: Alignment.centerLeft,
                              child: OpenClosedFilter(
                                value: _status,
                                onChanged: (v) => setState(() => _status = v),
                              ),
                            ),
                            const SizedBox(height: 8),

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
                                if (refresh == true) _fetchList(silent: true);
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
                  ],
                  isLoading: _isLoading,
                  error: loadError,
                  isEmpty: _visible.isEmpty,
                  emptyText: _status == 'ALL'
                      ? 'Tidak ada data Sales Order pada periode ini.'
                      : 'Tidak ada SO berstatus ${_status == 'OPEN' ? 'Open' : 'Closed'} pada periode ini.',
                  onRefresh: () => _fetchList(silent: true),
                  sliver: ResponsiveCardSliver(
                    horizontalPadding: horizontalPadding,
                    itemCount: _visible.length,
                    itemBuilder: (context, idx) => _buildSoCard(_visible[idx]),
                  ),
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
    final canEdit =
        editLockReason(
          statusEdit: item.ngedit,
          isClosed: item.isClosed,
          hasSpkPpic: item.hasSpkPpic,
          isSpkPpicClosed: item.spkPpicClose == 1,
          // Daftar tidak memuat status persetujuan; detail yang memeriksa.
          hasApprovedUbah: true,
          isKaosanApprovedCmo: item.divisiKode == 3 && item.isCmoApproved,
        ) ==
        null;
    final harga = item.harga ?? 0;
    final divisi = item.divisi.isNotEmpty
        ? item.divisi
        : item.divisiKode.toString();
    final kepentingan = item.kepentingan.toUpperCase();

    return RecentHighlight(
      active: item.nomor == _lastViewed,
      child: DocumentCard(
        nomor: item.nomor,
        status: AppBadge(
          label: item.status.toUpperCase(),
          variant: item.isClosed ? BadgeVariant.danger : BadgeVariant.success,
        ),
        customer: item.customer,
        title: item.nama,
        meta:
            '${_formatDate(item.tanggal)} • Dateline ${_formatDate(item.dateline)} • Divisi $divisi • ${item.cab}',
        sales: item.sales,
        badges: [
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
          AppBadge(
            label: item.kepentingan,
            variant: kepentingan.contains('TOP')
                ? BadgeVariant.danger
                : kepentingan.contains('URGENT')
                ? BadgeVariant.warning
                : BadgeVariant.primary,
          ),
          if (item.hasSpkPpic) AppBadge(label: 'PPIC: ${item.spkPpic}'),
          if (item.isCmoApproved)
            const AppBadge(label: 'CMO ACC', variant: BadgeVariant.success),
          if (item.ngedit.isNotEmpty)
            AppBadge(
              label: 'Edit: ${item.ngedit}',
              variant: item.ngedit == 'ACC'
                  ? BadgeVariant.success
                  : item.ngedit == 'WAIT'
                  ? BadgeVariant.warning
                  : BadgeVariant.danger,
            ),
          if (item.map.isNotEmpty)
            AppBadge(label: 'MAP: ${item.map}', variant: BadgeVariant.neutral),
          if (item.po.isNotEmpty)
            AppBadge(label: 'PO: ${item.po}', variant: BadgeVariant.neutral),
        ],
        amount: harga > 0 ? FormatHelper.currency(harga) : '-',
        onTap: () async {
          await context.push('/so/detail/${Uri.encodeComponent(item.nomor)}');
          _markViewed(item.nomor);
          _fetchList(silent: true);
        },
        onEdit: canEdit
            ? () async {
                final res = await context.push(
                  '/so/edit/${Uri.encodeComponent(item.nomor)}',
                );
                _markViewed(item.nomor);
                if (res == true) _fetchList(silent: true);
              }
            : null,
      ),
    );
  }
}
