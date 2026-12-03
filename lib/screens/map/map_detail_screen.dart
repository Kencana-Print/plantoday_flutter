import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/format_helper.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/map_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/map_repository.dart';
import '../../widgets/app_reload_button.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/app_button.dart';
import '../../widgets/ui/app_card.dart';
import '../../widgets/web_safe_network_image.dart';

class MapDetailScreen extends ConsumerStatefulWidget {
  final String nomor;

  const MapDetailScreen({super.key, required this.nomor});

  @override
  ConsumerState<MapDetailScreen> createState() => _MapDetailScreenState();
}

class _MapDetailScreenState extends ConsumerState<MapDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  MapDetailData? _detail;
  bool _isLoading = true;
  String? _errorMessage;
  int _imageCandidateIndex = 0;
  bool _isSizeExpanded = false;
  bool _isKomponenExpanded = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDetail();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(mapRepositoryProvider);
      final data = await repo.getDetail(widget.nomor);
      if (!mounted) return;

      if (data != null) {
        setState(() {
          _detail = data;
          _isLoading = false;
          _imageCandidateIndex = 0;
        });
      } else {
        setState(() {
          _errorMessage = 'Data Memo Approval Produk tidak ditemukan.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail MAP: $e';
        _isLoading = false;
      });
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    try {
      final clean = raw.trim().split('T')[0].split(' ')[0];
      final parts = clean.split('-');
      if (parts.length == 3) {
        final y = int.parse(parts[0]);
        final m = int.parse(parts[1]);
        final d = int.parse(parts[2]);
        const months = [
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
        if (m >= 1 && m <= 12) {
          return '$d ${months[m - 1]} $y';
        }
      }
      return raw;
    } catch (_) {
      return raw;
    }
  }

  int _calculateDaysRemaining(String? datelineStr) {
    if (datelineStr == null || datelineStr.isEmpty) return 0;
    try {
      final clean = datelineStr.trim().split('T')[0].split(' ')[0];
      final parts = clean.split('-');
      if (parts.length != 3) return 0;
      final target = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      return target.difference(today).inDays;
    } catch (_) {
      return 0;
    }
  }

  void _showImageZoom(BuildContext context, String imageUrl, String title) {
    final size = MediaQuery.of(context).size;
    final dialogWidth = (size.width * 0.9).clamp(320.0, 900.0);
    final dialogHeight = (size.height * 0.85).clamp(360.0, 720.0);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Center(
          child: Container(
            width: dialogWidth,
            height: dialogHeight,
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.5,
                    child: WebSafeNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      width: dialogWidth - 32,
                      height: dialogHeight - 64,
                      errorBuilder: (_, _, _) => const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                              size: 48,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Gambar tidak dapat dimuat atau belum diunggah',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 16,
                  right: 48,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleToggleClose() async {
    if (_detail == null) return;
    final nextState = _detail!.isClosed ? 'N' : 'Y';
    final actionLabel = _detail!.isClosed
        ? 'Buka Kembali (Open)'
        : 'Tutup (Close)';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Konfirmasi $actionLabel Transaksi'),
        content: Text(
          'Apakah Anda yakin ingin melakukan $actionLabel untuk ${_detail!.nomor}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final repo = ref.read(mapRepositoryProvider);
    final res = await repo.toggleClose(_detail!.nomor, nextState);
    if (!mounted) return;

    if (res.success) {
      AppToast.success(context, res.message);
      _loadDetail();
    } else {
      AppToast.error(context, res.message);
    }
  }

  Future<void> _handleToggleCmo() async {
    if (_detail == null) return;
    final repo = ref.read(mapRepositoryProvider);
    final res = _detail!.isCmoApproved
        ? await repo.batalApproveCmo(_detail!.nomor)
        : await repo.approveCmo(_detail!.nomor);

    if (!mounted) return;

    if (res.success) {
      AppToast.success(context, res.message);
      _loadDetail();
    } else {
      AppToast.error(context, res.message);
    }
  }

  Future<void> _handleRequestPin5() async {
    if (_detail == null) return;
    final alasanController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Pengajuan PIN 5 (Izin Edit MAP)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Transaksi yang sudah diclose atau periode tutup buku membutuhkan persetujuan manager untuk diedit.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanController,
              decoration: const InputDecoration(
                hintText: 'Tuliskan alasan mengapa MAP ini perlu diedit...',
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
              if (alasan.isEmpty) return;
              Navigator.pop(ctx);
              final repo = ref.read(mapRepositoryProvider);
              final res = await repo.requestPin5(_detail!.nomor, alasan);
              if (!mounted) return;

              if (res.success) {
                AppToast.success(context, 'Pengajuan PIN 5 berhasil dikirim.');
                _loadDetail();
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
    final user = ref.watch(authProvider).user;
    final isManager = user?.isManager ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Memo Approval (MAP)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.nomor,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Salin Nomor MAP',
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.nomor));
              AppToast.info(context, 'Nomor MAP disalin ke clipboard');
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AppReloadButton(onTap: _loadDetail, isLoading: _isLoading),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 960,
          child: _isLoading
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary),
                      SizedBox(height: 12),
                      Text(
                        'Memuat data MAP...',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                )
              : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        AppButton(
                          text: 'Coba Lagi',
                          variant: ButtonVariant.primary,
                          onPressed: _loadDetail,
                          width: 140,
                        ),
                      ],
                    ),
                  ),
                )
              : _detail == null
              ? const SizedBox.shrink()
              : RefreshIndicator(
                  onRefresh: _loadDetail,
                  notificationPredicate: (notification) =>
                      notification.depth == 0 || notification.depth == 2,
                  child: Column(
                    children: [
                      Expanded(
                        child: NestedScrollView(
                          headerSliverBuilder: (context, innerBoxIsScrolled) =>
                              [
                                // ── HERO BANNER SUMMARY ──
                                SliverToBoxAdapter(child: _buildHeroBanner()),

                                // ── FLOATING TAB BAR ──
                                SliverAppBar(
                                  automaticallyImplyLeading: false,
                                  backgroundColor: Colors.white,
                                  elevation: 0,
                                  floating: true,
                                  snap: true,
                                  pinned: false,
                                  toolbarHeight: 0,
                                  bottom: TabBar(
                                    controller: _tabController,
                                    isScrollable: true,
                                    tabAlignment: TabAlignment.start,
                                    labelColor: AppColors.primary,
                                    unselectedLabelColor: const Color(
                                      0xFF64748B,
                                    ),
                                    indicatorColor: AppColors.primary,
                                    indicatorWeight: 2.5,
                                    indicatorSize: TabBarIndicatorSize.label,
                                    dividerColor: const Color(0xFFE2E8F0),
                                    labelStyle: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    unselectedLabelStyle: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                    tabs: const [
                                      Tab(text: 'MAP'),
                                      Tab(text: 'Lain-lain'),
                                      Tab(text: 'Desain'),
                                    ],
                                  ),
                                ),
                              ],
                          body: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildTabSpesifikasi(_detail!),
                              _buildTabUkuran(_detail!),
                              _buildTabDesain(_detail!),
                            ],
                          ),
                        ),
                      ),

                      // ── BOTTOM ACTION BAR ──
                      _buildBottomActionBar(isManager),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  // ── HERO BANNER WIDGET ──
  Widget _buildHeroBanner() {
    final d = _detail!;
    final daysRemaining = _calculateDaysRemaining(d.dateline);
    final isLate = daysRemaining < 0 && !d.isClosed;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.nama.isNotEmpty ? d.nama : '(Tanpa Nama Pekerjaan)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (d.nama2.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        d.nama2,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Customer: ${d.cusNama.isNotEmpty ? d.cusNama : '-'} ${d.cusKode.isNotEmpty ? '(${d.cusKode})' : ''}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (d.nominal > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Total Nominal',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                    Text(
                      FormatHelper.currency(d.nominal),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Date & Dateline row
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Tgl: ${_formatDate(d.tanggal)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 14,
                    color: isLate ? Colors.red : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dateline: ${_formatDate(d.dateline)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isLate ? FontWeight.bold : FontWeight.normal,
                      color: isLate
                          ? Colors.red.shade700
                          : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
              if (!d.isClosed && d.dateline.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isLate
                        ? Colors.red.shade50
                        : (daysRemaining == 0
                              ? Colors.amber.shade50
                              : Colors.blue.shade50),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isLate
                          ? Colors.red.shade200
                          : (daysRemaining == 0
                                ? Colors.amber.shade300
                                : Colors.blue.shade200),
                    ),
                  ),
                  child: Text(
                    isLate
                        ? 'Lewat ${daysRemaining.abs()} hari'
                        : (daysRemaining == 0
                              ? 'Hari Ini'
                              : 'Sisa $daysRemaining hari'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isLate
                          ? Colors.red.shade800
                          : (daysRemaining == 0
                                ? Colors.amber.shade900
                                : Colors.blue.shade800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Badges Wrap
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Divisi Badge
              AppBadge(
                label: 'Divisi ${d.divisi}',
                variant: BadgeVariant.primary,
              ),

              // Workshop Cabang
              AppBadge(
                label: 'Pabrik: ${d.cab}',
                variant: BadgeVariant.neutral,
              ),

              // Status Close
              AppBadge(
                label: d.isClosed ? 'CLOSED' : 'OPEN',
                variant: d.isClosed
                    ? BadgeVariant.danger
                    : BadgeVariant.success,
              ),

              // CMO Status
              if (d.isCmoApproved)
                AppBadge(
                  label: 'CMO ACC (${d.cmoUser.isNotEmpty ? d.cmoUser : 'OK'})',
                  variant: BadgeVariant.success,
                ),

              // BAST Status
              AppBadge(
                label: 'BAST: ${d.beritaAcara}',
                variant: d.beritaAcara == 'SUDAH'
                    ? BadgeVariant.success
                    : BadgeVariant.warning,
              ),

              // Surat Jalan
              if (d.suratJalan.isNotEmpty)
                AppBadge(
                  label: 'SJ: ${d.suratJalan}',
                  variant: BadgeVariant.primary,
                ),

              // SPK / SO Terkait
              if (d.spkNomor.isNotEmpty)
                AppBadge(
                  label: d.spkNomor.toUpperCase().startsWith('SO')
                      ? 'SO: ${d.spkNomor}'
                      : 'SPK: ${d.spkNomor}',
                  variant: BadgeVariant.primary,
                ),

              // Status Kerja Kilat
              if (d.statusKerja.toUpperCase() == 'KILAT')
                const AppBadge(
                  label: 'KERJA KILAT',
                  variant: BadgeVariant.danger,
                  icon: Icons.bolt,
                ),

              // Status PIN Edit
              if (d.statusEdit.isNotEmpty)
                AppBadge(
                  label: 'Edit: ${d.statusEdit}',
                  variant: d.statusEdit == 'ACC'
                      ? BadgeVariant.success
                      : BadgeVariant.warning,
                ),

              // Tutup Buku Lock
              if (d.isTutupBuku)
                const AppBadge(
                  label: 'TUTUP BUKU',
                  variant: BadgeVariant.danger,
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── TAB 1: INFORMASI & SPESIFIKASI ──
  Widget _buildTabSpesifikasi(MapDetailData d) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Entitas & Customer
          _buildSectionCard(
            title: 'Entitas & Relasi Transaksi',
            icon: Icons.business_outlined,
            children: [
              _buildInfoRow('Perusahaan', d.perushNama),
              _buildInfoRow(
                'Customer',
                '${d.cusNama.isNotEmpty ? d.cusNama : '-'} (${d.cusKode})',
              ),
              if (d.cusPerfect == 'Y')
                _buildInfoRow(
                  'Status Customer',
                  'Customer Perfect / Prioritas',
                  valueColor: Colors.amber.shade900,
                ),
              _buildInfoRow('Sales / PIC', d.salNama),
              _buildInfoRow('Workshop Produksi', '${d.cab} • ${d.workshop}'),
            ],
          ),
          const SizedBox(height: 12),

          // 2. Referensi Order (Interactive Links)
          if (d.spkNomor.isNotEmpty ||
              d.mhNomor.isNotEmpty ||
              d.penNomor.isNotEmpty ||
              d.spkLama.isNotEmpty) ...[
            _buildSectionCard(
              title: 'Referensi Dokumen Terkait',
              icon: Icons.link_rounded,
              children: [
                if (d.mhNomor.isNotEmpty)
                  _buildLinkedDocTile(
                    label: 'No. Minta Harga (MH)',
                    docNumber: d.mhNomor,
                    icon: Icons.receipt_long_rounded,
                    iconColor: const Color(0xFF0284C7),
                    iconBgColor: const Color(0xFFE0F2FE),
                    onTap: () {
                      context.push(
                        '/permintaan-harga/${Uri.encodeComponent(d.mhNomor)}',
                      );
                    },
                  ),
                if (d.penNomor.isNotEmpty)
                  _buildLinkedDocTile(
                    label: d.penId.isNotEmpty
                        ? 'No. Penawaran (ID: ${d.penId})'
                        : 'No. Penawaran',
                    docNumber: d.penNomor,
                    icon: Icons.description_outlined,
                    iconColor: const Color(0xFF0D9488),
                    iconBgColor: const Color(0xFFCCFBF1),
                    onTap: () {
                      context.push(
                        '/penawaran/${Uri.encodeComponent(d.penNomor)}',
                      );
                    },
                  ),
                if (d.spkNomor.isNotEmpty)
                  _buildLinkedDocTile(
                    label: d.spkNomor.toUpperCase().startsWith('SO')
                        ? 'No. Sales Order (SO)'
                        : 'No. SPK Terkait',
                    docNumber: d.spkNomor,
                    icon: Icons.assignment_outlined,
                    iconColor: const Color(0xFF4F46E5),
                    iconBgColor: const Color(0xFFEEF2FF),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: d.spkNomor));
                      AppToast.info(
                        context,
                        'Nomor ${d.spkNomor} disalin ke clipboard',
                      );
                    },
                  ),
                if (d.spkLama.isNotEmpty)
                  _buildLinkedDocTile(
                    label: 'No. MAP / Referensi Lama',
                    docNumber: d.spkLama,
                    icon: Icons.history_edu_rounded,
                    iconColor: const Color(0xFFEA580C),
                    iconBgColor: const Color(0xFFFFEDD5),
                    onTap: () {
                      context.push(
                        '/map/detail/${Uri.encodeComponent(d.spkLama)}',
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // 3. Nilai Finansial & Harga
          _buildSectionCard(
            title: 'Nilai Finansial & Harga',
            icon: Icons.account_balance_wallet_outlined,
            children: [
              _buildInfoRow(
                'Harga Jual',
                d.harga > 0 ? FormatHelper.currency(d.harga) : '-',
              ),
              _buildInfoRow(
                'Harga Riil',
                d.hargaRiil > 0 ? FormatHelper.currency(d.hargaRiil) : '-',
              ),
              _buildInfoRow('Jumlah Pesanan', '${d.jumlah} pcs'),
              if (d.rencanaOrder > 0)
                _buildInfoRow('Rencana Produksi', '${d.rencanaOrder} pcs'),
              const Divider(height: 12),
              _buildInfoRow(
                'Total Nominal',
                d.nominal > 0 ? FormatHelper.currency(d.nominal) : '-',
                isBold: true,
                valueColor: const Color(0xFF10B981),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Spesifikasi Fisik Produk
          _buildSectionCard(
            title: 'Spesifikasi Fisik & Cetak',
            icon: Icons.tune_rounded,
            children: [
              _buildInfoRow('Jenis Order', d.joNama),
              _buildInfoRow(
                'Tipe SPK',
                d.tipeSpk.isNotEmpty ? d.tipeSpk : 'Standard',
              ),
              if (d.rencanaSize.isNotEmpty)
                _buildInfoRow('Rencana Size (Divisi 4)', d.rencanaSize),
              _buildInfoRow('Bahan / Kain', d.bahan.isNotEmpty ? d.bahan : '-'),
              _buildInfoRow('Gramasi', d.gramasi.isNotEmpty ? d.gramasi : '-'),
              _buildInfoRow(
                'Finishing',
                d.finishing.isNotEmpty ? d.finishing : '-',
              ),
              _buildInfoRow(
                'Dimensi (P x L)',
                (d.panjang > 0 || d.lebar > 0)
                    ? '${d.panjang} cm x ${d.lebar} cm'
                    : (d.ukuran.isNotEmpty ? d.ukuran : '-'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Catatan & Keterangan Tambahan
          _buildSectionCard(
            title: 'Keterangan & Catatan Khusus',
            icon: Icons.notes_rounded,
            children: [
              _buildInfoRow(
                'Keterangan',
                d.keterangan.isNotEmpty ? d.keterangan : '-',
              ),
              _buildInfoRow(
                'Catatan Khusus',
                d.catatan.isNotEmpty ? d.catatan : '-',
              ),
              if (d.revisiNo > 0) ...[
                const Divider(height: 12),
                _buildInfoRow('Riwayat Revisi', 'Revisi ke-${d.revisiNo}'),
                if (d.tipeRevisi.isNotEmpty)
                  _buildInfoRow('Tipe Revisi', d.tipeRevisi),
                _buildInfoRow(
                  'Alasan Revisi',
                  d.ketRevisi.isNotEmpty ? d.ketRevisi : '-',
                ),
              ],
            ],
          ),
          if (d.userCreate.isNotEmpty || d.dateCreate.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSectionCard(
              title: 'Informasi Pembuatan Dokumen',
              icon: Icons.history_rounded,
              children: [
                if (d.userCreate.isNotEmpty)
                  _buildInfoRow('Dibuat Oleh', d.userCreate),
                if (d.dateCreate.isNotEmpty)
                  _buildInfoRow('Waktu Dibuat', _formatDate(d.dateCreate)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── TAB 2: UKURAN & DOKUMEN (PO / ACC) ──
  Widget _buildTabUkuran(MapDetailData d) {
    final poImg = d.poImageUrl();
    final accImg = d.accImageUrl();
    final filledSizes = d.sizes
        .where((s) => s.qty > 0 || s.lb > 0 || s.pb > 0)
        .toList();
    final visibleSizes = _isSizeExpanded ? d.sizes : filledSizes;

    final filledKomponen = d.komponen
        .where((k) => k.pakai || k.ket.trim().isNotEmpty)
        .toList();
    final visibleKomponen = _isKomponenExpanded ? d.komponen : filledKomponen;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Breakdown Tabel Ukuran
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: d.sizes.isEmpty
                      ? null
                      : () => setState(() => _isSizeExpanded = !_isSizeExpanded),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.format_size,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Breakdown Ukuran & Dimensi',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (filledSizes.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${filledSizes.length} terisi',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        if (d.sizes.isNotEmpty)
                          _buildDropdownToggleChip(_isSizeExpanded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Total Qty: ${d.totalSizeQty} pcs',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(height: 12),

                // Table
                if (d.sizes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Tidak ada rincian ukuran.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                else if (visibleSizes.isEmpty)
                  _buildCollapsedEmptyPrompt(
                    label:
                        'Belum ada size terisi (${d.sizes.length} ukuran tersedia) · Ketuk untuk buka',
                    onTap: () => setState(() => _isSizeExpanded = true),
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Table(
                        columnWidths: const {
                          0: FlexColumnWidth(1),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(2),
                          3: FlexColumnWidth(2),
                          4: FlexColumnWidth(2),
                        },
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        children: [
                          // Table Header
                          TableRow(
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                            ),
                            children: [
                              _buildTableHeaderCell('No'),
                              _buildTableHeaderCell('Size'),
                              _buildTableHeaderCell('Qty'),
                              _buildTableHeaderCell('LB (cm)'),
                              _buildTableHeaderCell('PB (cm)'),
                            ],
                          ),
                          // Table Rows
                          ...visibleSizes.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final s = entry.value;
                            final isOdd = idx % 2 == 1;
                            final hasQty = s.qty > 0;

                            return TableRow(
                              decoration: BoxDecoration(
                                color: hasQty
                                    ? (isOdd
                                          ? const Color(0xFFF8FAFC)
                                          : Colors.white)
                                    : (isOdd
                                          ? const Color(0xFFFAFAFA)
                                          : Colors.white),
                              ),
                              children: [
                                _buildTableCell(
                                  s.no.isNotEmpty ? s.no : '${idx + 1}',
                                  isDim: !hasQty,
                                ),
                                _buildTableCell(
                                  s.size,
                                  isBold: hasQty,
                                  isDim: !hasQty,
                                ),
                                _buildTableCell(
                                  '${s.qty}',
                                  isBold: hasQty,
                                  isDim: !hasQty,
                                ),
                                _buildTableCell(
                                  s.lb > 0 ? '${s.lb}' : '-',
                                  isDim: !hasQty,
                                ),
                                _buildTableCell(
                                  s.pb > 0 ? '${s.pb}' : '-',
                                  isDim: !hasQty,
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  if (d.sizes.length > visibleSizes.length ||
                      _isSizeExpanded) ...[
                    const SizedBox(height: 8),
                    _buildExpandFooterLink(
                      isExpanded: _isSizeExpanded,
                      totalCount: d.sizes.length,
                      onTap: () =>
                          setState(() => _isSizeExpanded = !_isSizeExpanded),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Komponen Jahit & Aksesoris
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: d.komponen.isEmpty
                      ? null
                      : () => setState(
                            () => _isKomponenExpanded = !_isKomponenExpanded,
                          ),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.style_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Komponen Khusus & Aksesoris',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (filledKomponen.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '${filledKomponen.length} dipilih',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        if (d.komponen.isNotEmpty)
                          _buildDropdownToggleChip(_isKomponenExpanded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                if (d.komponen.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'Tidak ada komponen tambahan.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                else if (visibleKomponen.isEmpty)
                  _buildCollapsedEmptyPrompt(
                    label:
                        'Belum ada komponen dipilih (${d.komponen.length} tersedia) · Ketuk untuk buka',
                    onTap: () => setState(() => _isKomponenExpanded = true),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: visibleKomponen.map((k) {
                      final isPakai = k.pakai;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isPakai
                              ? const Color(0xFFEEF2FF)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isPakai
                                ? const Color(0xFFC7D2FE)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPakai
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 14,
                              color: isPakai ? AppColors.primary : Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              k.nama,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isPakai
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isPakai
                                    ? const Color(0xFF312E81)
                                    : Colors.black54,
                              ),
                            ),
                            if (k.ket.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  k.ket,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  if (d.komponen.length > visibleKomponen.length ||
                      _isKomponenExpanded) ...[
                    const SizedBox(height: 8),
                    _buildExpandFooterLink(
                      isExpanded: _isKomponenExpanded,
                      totalCount: d.komponen.length,
                      onTap: () => setState(
                        () => _isKomponenExpanded = !_isKomponenExpanded,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Purchase Order Customer
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Purchase Order (PO) Customer',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildInfoRow(
                  'Nomor PO',
                  d.nomorPo.isNotEmpty ? d.nomorPo : '(Tanpa Nomor PO)',
                  isCopyable: d.nomorPo.isNotEmpty,
                ),
                _buildInfoRow('Tanggal PO', _formatDate(d.tglPo)),
                _buildInfoRow(
                  'Status PO ACC',
                  d.nopoAcc.isNotEmpty ? d.nopoAcc : 'Normal',
                ),
                const SizedBox(height: 12),

                // Attachment PO Preview
                const Text(
                  'Lampiran Dokumen / Bukti PO:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                _buildThumbnailCard(
                  url: poImg,
                  title: 'Lampiran PO - ${d.nomor}',
                  subtitle: 'Dokumen / Bukti PO Customer',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Persetujuan Customer (ACC)
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Persetujuan Customer (ACC)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildInfoRow(
                  'Status ACC',
                  d.isAccCustomer ? 'Disetujui oleh Customer' : 'Belum ACC',
                  valueColor: d.isAccCustomer
                      ? const Color(0xFF10B981)
                      : Colors.red,
                  isBold: true,
                ),
                _buildInfoRow('Tanggal ACC', _formatDate(d.accTanggal)),
                const SizedBox(height: 12),

                // Attachment ACC Preview
                const Text(
                  'Bukti Screenshot ACC Customer:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                _buildThumbnailCard(
                  url: accImg,
                  title: 'Bukti ACC - ${d.nomor}',
                  subtitle: 'Tangkapan Layar Chat / Persetujuan Customer',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── TAB 3: DESAIN VISUAL ──
  Widget _buildTabDesain(MapDetailData d) {
    final candidates = d.imageCandidates;
    final activeImg = _imageCandidateIndex < candidates.length
        ? candidates[_imageCandidateIndex]
        : d.mainImageUrl();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Desain Produk',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (d.isDesignBaru)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: d.isDesignDone
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: d.isDesignDone
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Text(
                              d.isDesignDone ? 'Desain Baru (Selesai)' : 'Desain Baru',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: d.isDesignDone
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: 'Perbesar / Fullscreen',
                          icon: const Icon(
                            Icons.fullscreen,
                            color: AppColors.primary,
                          ),
                          onPressed: () => _showImageZoom(
                            context,
                            activeImg,
                            'Desain MAP - ${d.nomor}',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Large Preview
                GestureDetector(
                  onTap: () => _showImageZoom(
                    context,
                    activeImg,
                    'Desain MAP - ${d.nomor}',
                  ),
                  child: Container(
                    width: double.infinity,
                    height: 380,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          WebSafeNetworkImage(
                            imageUrl: activeImg,
                            fit: BoxFit.contain,
                            width: double.infinity,
                            height: 380,
                            errorBuilder: (_, _, _) {
                              if (_imageCandidateIndex + 1 <
                                  candidates.length) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted) {
                                    setState(() {
                                      _imageCandidateIndex++;
                                    });
                                  }
                                });
                              }
                              return const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 54,
                                      color: Colors.black26,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Belum ada gambar desain diunggah',
                                      style: TextStyle(
                                        color: Colors.black45,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Zoom Gambar',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── HELPER: SECTION CARD ──
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  // ── HELPER: INTERACTIVE LINKED DOC TILE ──
  Widget _buildLinkedDocTile({
    required String label,
    required String docNumber,
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = AppColors.primary,
    Color iconBgColor = const Color(0xFFEEF2FF),
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        docNumber,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Salin $label',
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: docNumber));
                    AppToast.info(context, '$label disalin ke clipboard');
                  },
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Buka',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── HELPER: INFO ROW ──
  Widget _buildInfoRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
    bool isCopyable = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                      color: valueColor ?? const Color(0xFF0F172A),
                    ),
                  ),
                ),
                if (isCopyable && value.isNotEmpty && value != '-')
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: value));
                      AppToast.info(context, '$label disalin');
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── HELPER: TABLE CELLS ──
  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF334155),
        ),
      ),
    );
  }

  Widget _buildTableCell(
    String text, {
    bool isBold = false,
    bool isDim = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: isDim ? Colors.grey.shade400 : const Color(0xFF0F172A),
        ),
      ),
    );
  }

  // ── HELPER: DROPDOWN EXPAND CONTROLS ──
  Widget _buildDropdownToggleChip(bool isExpanded) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isExpanded ? 'Tutup' : 'Buka',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            size: 18,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsedEmptyPrompt({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.expand_more, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandFooterLink({
    required bool isExpanded,
    required int totalCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isExpanded ? Icons.unfold_less : Icons.unfold_more,
              size: 15,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Text(
              isExpanded ? 'Tutup' : 'Tampilkan semua ($totalCount)',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── HELPER: THUMBNAIL CARD ──
  Widget _buildThumbnailCard({
    required String url,
    required String title,
    required String subtitle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 48,
            height: 48,
            color: const Color(0xFFE2E8F0),
            child: WebSafeNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.grey,
                size: 24,
              ),
            ),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        trailing: const Icon(Icons.zoom_in, color: AppColors.primary, size: 20),
        onTap: () => _showImageZoom(context, url, title),
      ),
    );
  }

  // ── BOTTOM ACTION BAR ──
  Widget _buildBottomActionBar(bool isManager) {
    final d = _detail!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          // 1. Edit MAP
          Expanded(
            child: AppButton(
              text: 'Edit MAP',
              icon: Icons.edit_outlined,
              variant: ButtonVariant.primary,
              height: 42,
              onPressed: () async {
                final refresh = await context.push(
                  '/map/edit/${Uri.encodeComponent(d.nomor)}',
                  extra: d.nomor,
                );
                if (refresh == true) _loadDetail();
              },
            ),
          ),
          const SizedBox(width: 8),

          // 2. Close / Open Transaksi
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: d.isClosed
                  ? Colors.teal
                  : Colors.orange.shade800,
              side: BorderSide(
                color: d.isClosed ? Colors.teal : Colors.orange.shade800,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            icon: Icon(d.isClosed ? Icons.lock_open : Icons.lock, size: 16),
            label: Text(
              d.isClosed ? 'Open' : 'Close',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            onPressed: _handleToggleClose,
          ),
          const SizedBox(width: 8),

          // 3. CMO Button (if Manager)
          if (isManager) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: d.isCmoApproved
                    ? Colors.red.shade700
                    : Colors.green.shade700,
                side: BorderSide(
                  color: d.isCmoApproved
                      ? Colors.red.shade300
                      : Colors.green.shade300,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              icon: Icon(
                d.isCmoApproved
                    ? Icons.cancel_outlined
                    : Icons.check_circle_outline,
                size: 16,
              ),
              label: Text(
                d.isCmoApproved ? 'Batal CMO' : 'Approve CMO',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: _handleToggleCmo,
            ),
            const SizedBox(width: 8),
          ],

          // 4. Request PIN 5
          IconButton(
            tooltip: 'Ajukan PIN 5 (Izin Edit)',
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF1F5F9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.key, size: 18, color: Color(0xFF475569)),
            onPressed: _handleRequestPin5,
          ),
        ],
      ),
    );
  }
}
