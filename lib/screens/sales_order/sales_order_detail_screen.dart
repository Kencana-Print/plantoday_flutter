import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/format_helper.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/sales_order_model.dart';
import '../../repositories/sales_order_repository.dart';
import '../../widgets/app_reload_button.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/app_button.dart';
import '../../widgets/ui/app_card.dart';
import '../../widgets/web_safe_network_image.dart';

class SalesOrderDetailScreen extends ConsumerStatefulWidget {
  final String nomor;

  const SalesOrderDetailScreen({super.key, required this.nomor});

  @override
  ConsumerState<SalesOrderDetailScreen> createState() =>
      _SalesOrderDetailScreenState();
}

class _SalesOrderDetailScreenState extends ConsumerState<SalesOrderDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  SalesOrderDetailData? _detail;
  bool _isLoading = true;
  String? _errorMessage;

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
      final repo = ref.read(salesOrderRepositoryProvider);
      final data = await repo.getDetail(widget.nomor);
      if (!mounted) return;

      if (data != null) {
        setState(() {
          _detail = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Data Sales Order tidak ditemukan.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat detail SO: $e';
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
          'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
          'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
        ];
        if (m >= 1 && m <= 12) return '$d ${months[m - 1]} $y';
      }
      return raw;
    } catch (_) {
      return raw;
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
                            Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
                            SizedBox(height: 8),
                            Text(
                              'Gambar tidak dapat dimuat atau belum diunggah',
                              style: TextStyle(color: Colors.white70, fontSize: 13),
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
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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
    final willClose = !_detail!.isClosed;
    String alasan = '';

    if (willClose) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Close Sales Order'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Alasan Close *',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Close Order'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      alasan = ctrl.text.trim();
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Konfirmasi Buka Kembali SO'),
          content: Text('Apakah Anda yakin ingin membuka kembali SO ${_detail!.nomor}?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Open Transaksi'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.toggleClose(_detail!.nomor, isClose: willClose, alasan: alasan);
    if (!mounted) return;
    if (res.success) {
      AppToast.success(context, res.message);
      _loadDetail();
    } else {
      AppToast.error(context, res.message);
    }
  }

  Future<void> _handleRequestPin() async {
    if (_detail == null) return;
    final ctrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Pengajuan PIN 5 (Izin Ubah Data SO)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SO yang sudah memiliki SPK PPIC Close, melewati tutup buku, atau sudah diinvoice membutuhkan persetujuan manager untuk diedit.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                hintText: 'Tuliskan alasan mengapa SO ini perlu diubah...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final alasan = ctrl.text.trim();
              if (alasan.isEmpty) return;
              Navigator.pop(ctx);
              final repo = ref.read(salesOrderRepositoryProvider);
              final res = await repo.requestPin(_detail!.nomor, alasan);
              if (!mounted) return;
              if (res.success) {
                AppToast.success(context, 'Pengajuan PIN berhasil dikirim.');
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
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Sales Order (SO)',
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
            tooltip: 'Salin Nomor SO',
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.nomor));
              AppToast.info(context, 'Nomor SO disalin ke clipboard');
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
                      Text('Memuat data Sales Order...', style: TextStyle(color: Colors.grey, fontSize: 13)),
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
                            const Icon(Icons.error_outline, size: 48, color: Colors.red),
                            const SizedBox(height: 12),
                            Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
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
                                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                                    SliverToBoxAdapter(child: _buildHeroBanner()),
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
                                        unselectedLabelColor: const Color(0xFF64748B),
                                        indicatorColor: AppColors.primary,
                                        indicatorWeight: 2.5,
                                        indicatorSize: TabBarIndicatorSize.label,
                                        dividerColor: const Color(0xFFE2E8F0),
                                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                                        tabs: const [
                                          Tab(text: 'Sales Order'),
                                          Tab(text: 'Detail & Ukuran'),
                                          Tab(text: 'Desain'),
                                        ],
                                      ),
                                    ),
                                  ],
                                  body: TabBarView(
                                    controller: _tabController,
                                    children: [
                                      _buildTabUmum(),
                                      _buildTabDetail(),
                                      _buildTabDesain(),
                                    ],
                                  ),
                                ),
                              ),
                              _buildActionBar(),
                            ],
                          ),
                        ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    final d = _detail!;
    final kurang = d.jumlah - d.jumlahKirim;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppBadge(
                label: d.isClosed ? 'CLOSED' : 'OPEN',
                variant: d.isClosed ? BadgeVariant.danger : BadgeVariant.success,
              ),
              AppBadge(
                label: d.statusKerja,
                variant: d.statusKerja.toUpperCase().contains('TOP')
                    ? BadgeVariant.danger
                    : d.statusKerja.toUpperCase().contains('URGENT')
                        ? BadgeVariant.warning
                        : BadgeVariant.primary,
              ),
              if (d.hasSpkPpic)
                AppBadge(label: 'PPIC: ${d.spkPpic}', variant: BadgeVariant.primary),
              if (d.isCmoApproved)
                const AppBadge(label: 'CMO ACC', variant: BadgeVariant.success),
              if (d.ngedit.isNotEmpty)
                AppBadge(
                  label: 'PIN: ${d.ngedit}',
                  variant: d.ngedit == 'ACC' ? BadgeVariant.success : BadgeVariant.warning,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            d.nama.isNotEmpty ? d.nama : '-',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
          ),
          if (d.nama2.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(d.nama2, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${d.cusNama.isNotEmpty ? d.cusNama : d.cusKode} • Cab: ${d.cab}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                ),
              ),
              if (d.harga > 0)
                Text(
                  FormatHelper.currency(d.harga),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.green),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _metricCell('Tgl Order', _formatDate(d.tanggal)),
                _metricCell('Dateline', _formatDate(d.dateline)),
                _metricCell('Pesan', '${d.jumlah}'),
                _metricCell('Kirim', '${d.jumlahKirim}'),
                _metricCell('Kurang', '$kurang', highlight: kurang > 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCell(String label, String val, {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: highlight ? Colors.red.shade700 : const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildTabUmum() {
    final d = _detail!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Informasi Utama', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 10),
                _infoRow('Nomor SO', d.nomor),
                _infoRow('Perusahaan', '${d.perushKode} - ${d.perushNama}'),
                _infoRow('Customer', '${d.cusKode} - ${d.cusNama}'),
                _infoRow('Salesman', '${d.salKode} - ${d.salNama}'),
                _infoRow('Divisi', d.divisi),
                _infoRow('Jenis Order', '${d.joKode} - ${d.joNama}'),
                _infoRow('Tipe', d.tipe.isNotEmpty ? d.tipe : '-'),
                _infoRow('Workshop', d.workshop.isNotEmpty ? d.workshop : d.cab),
                if (d.mapNomor.isNotEmpty) _infoRow('Referensi MAP', d.mapNomor),
                if (d.repeatNomor.isNotEmpty) _infoRow('Repeat SO', d.repeatNomor),
                if (d.penNomor.isNotEmpty)
                  _infoRow(
                    'No. Penawaran',
                    d.penId.isNotEmpty
                        ? '${d.penNomor} (ID: ${d.penId})'
                        : d.penNomor,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Spesifikasi Teknis & Finansial', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 10),
                _infoRow('Harga Jual', FormatHelper.currency(d.harga)),
                _infoRow('Harga Riil', FormatHelper.currency(d.hargaRiil)),
                if (d.ketPo.isNotEmpty) _infoRow('Ket. PO', d.ketPo),
                _infoRow('Ukuran / Dimensi', d.ukuran.isNotEmpty ? d.ukuran : '${d.panjang} x ${d.lebar} m'),
                _infoRow('Bahan / Kain', d.bahan.isNotEmpty ? d.bahan : '-'),
                _infoRow('Gramasi', d.gramasi.isNotEmpty ? d.gramasi : '-'),
                _infoRow('Finishing', d.finishing.isNotEmpty ? d.finishing : '-'),
                _infoRow('Aplikasi', [
                  if (d.sablon) 'Sablon',
                  if (d.bordir) 'Bordir',
                  if (d.sublim) 'Sublim',
                ].join(', ').isNotEmpty ? [
                  if (d.sablon) 'Sablon',
                  if (d.bordir) 'Bordir',
                  if (d.sublim) 'Sublim',
                ].join(', ') : '-'),
                if (d.keterangan.isNotEmpty) _infoRow('Keterangan', d.keterangan),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Dokumen PO & Persetujuan Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 10),
                _infoRow('Nomor PO', d.nomorPo.isNotEmpty ? d.nomorPo : '-'),
                _infoRow('Tanggal PO', _formatDate(d.tglPo)),
                _infoRow('Dateline PO', _formatDate(d.datelinePo)),
                _infoRow('ACC Customer', d.isAccCustomer ? 'SUDAH (${_formatDate(d.accTanggal)})' : 'BELUM'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
          ),
        ],
      ),
    );
  }

  Widget _buildTabDetail() {
    final d = _detail!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Breakdown Size (Total: ${d.totalSizeQty})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                if (d.sizes.isEmpty)
                  const Text('Tidak ada rincian size.', style: TextStyle(fontSize: 12, color: Colors.grey))
                else
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnWidths: const {
                      0: FlexColumnWidth(1.5),
                      1: FlexColumnWidth(1.2),
                      2: FlexColumnWidth(1.2),
                      3: FlexColumnWidth(1.2),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: Colors.grey.shade100),
                        children: const [
                          Padding(padding: EdgeInsets.all(8), child: Text('Size', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(8), child: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(8), child: Text('LD', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(8), child: Text('PB', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        ],
                      ),
                      ...d.sizes.map((s) => TableRow(
                        children: [
                          Padding(padding: const EdgeInsets.all(8), child: Text(s.size, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                          Padding(padding: const EdgeInsets.all(8), child: Text('${s.qty}', style: const TextStyle(fontSize: 12))),
                          Padding(padding: const EdgeInsets.all(8), child: Text('${s.ld}', style: const TextStyle(fontSize: 12))),
                          Padding(padding: const EdgeInsets.all(8), child: Text('${s.pb}', style: const TextStyle(fontSize: 12))),
                        ],
                      )),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Komponen Khusus', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 10),
                if (d.komponen.where((k) => k.pakai).isEmpty)
                  const Text('Tidak ada komponen khusus yang dipilih.', style: TextStyle(fontSize: 12, color: Colors.grey))
                else
                  ...d.komponen.where((k) => k.pakai).map((k) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle_outline, size: 16, color: Colors.green),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('${k.nama}: ${k.ket.isNotEmpty ? k.ket : "-"}', style: const TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Alokasi Pengiriman', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 10),
                if (d.alokasi.isEmpty)
                  const Text('Tidak ada alokasi pengiriman terpisah.', style: TextStyle(fontSize: 12, color: Colors.grey))
                else
                  ...d.alokasi.map((a) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(a.toko.isNotEmpty ? a.toko : 'Tujuan #${a.urut}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                AppBadge(label: 'Qty: ${a.jumlah}', variant: BadgeVariant.primary),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${a.alamat}, ${a.kota}', style: const TextStyle(fontSize: 12)),
                            if (a.person.isNotEmpty || a.hp.isNotEmpty)
                              Text('PIC: ${a.person} (${a.hp})', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          ],
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabDesain() {
    final d = _detail!;
    final mainUrl = d.mainImageUrl();
    final accUrl = d.accImageUrl();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Foto Desain / Mockup Utama', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _showImageZoom(context, mainUrl, 'Desain ${d.nomor}'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: WebSafeNetworkImage(
                      imageUrl: mainUrl,
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        height: 150,
                        width: double.infinity,
                        color: Colors.grey.shade100,
                        alignment: Alignment.center,
                        child: const Text('Belum ada gambar desain', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bukti Persetujuan Customer (ACC)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _showImageZoom(context, accUrl, 'Bukti ACC ${d.nomor}'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: WebSafeNetworkImage(
                      imageUrl: accUrl,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        height: 120,
                        width: double.infinity,
                        color: Colors.grey.shade100,
                        alignment: Alignment.center,
                        child: const Text('Belum ada bukti ACC', style: TextStyle(color: Colors.grey, fontSize: 12)),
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

  Widget _buildActionBar() {
    final d = _detail!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: Icon(d.isClosed ? Icons.lock_open : Icons.lock, size: 16),
              label: Text(d.isClosed ? 'Open' : 'Close', style: const TextStyle(fontSize: 12)),
              onPressed: _handleToggleClose,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.key, size: 16),
              label: const Text('PIN 5', style: TextStyle(fontSize: 12)),
              onPressed: _handleRequestPin,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: AppButton(
              text: 'Edit SO',
              onPressed: () async {
                final refresh = await context.push('/so/edit/${Uri.encodeComponent(d.nomor)}');
                if (refresh == true) _loadDetail();
              },
            ),
          ),
        ],
      ),
    );
  }
}
