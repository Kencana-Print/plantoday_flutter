import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/document_edit_access.dart';
import '../../core/utils/format_helper.dart';
import '../../models/sales_order_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/sales_order_repository.dart';
import '../../widgets/close_reason_dialog.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/detail_widgets.dart';

class SalesOrderDetailScreen extends ConsumerStatefulWidget {
  final String nomor;

  const SalesOrderDetailScreen({super.key, required this.nomor});

  @override
  ConsumerState<SalesOrderDetailScreen> createState() =>
      _SalesOrderDetailScreenState();
}

class _SalesOrderDetailScreenState
    extends ConsumerState<SalesOrderDetailScreen> {
  SalesOrderDetailData? _detail;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDetail();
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

  Future<void> _handleToggleClose() async {
    if (_detail == null) return;
    final willClose = !_detail!.isClosed;
    String alasan = '';

    if (willClose) {
      final picked = await showCloseReasonDialog(
        context,
        title: 'Close Sales Order',
        nomor: _detail!.nomor,
      );
      if (picked == null) return;
      alasan = picked;
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => DetailDialog(
          title: 'Konfirmasi Buka Kembali SO',
          message:
              'Apakah Anda yakin ingin membuka kembali SO ${_detail!.nomor}?',
          confirmText: 'Open Transaksi',
          onConfirm: () => Navigator.pop(ctx, true),
        ),
      );
      if (confirm != true) return;
    }

    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.toggleClose(
      _detail!.nomor,
      isClose: willClose,
      alasan: alasan,
    );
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
      builder: (ctx) => DetailDialog(
        title: 'Pengajuan PIN 5 (Izin Ubah Data SO)',
        message:
            'SO yang sudah memiliki SPK PPIC Close, melewati tutup buku, atau sudah diinvoice membutuhkan persetujuan manager untuk diedit.',
        controller: ctrl,
        fieldHint: 'Tuliskan alasan mengapa SO ini perlu diubah...',
        confirmText: 'Kirim Pengajuan',
        onConfirm: () async {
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    return DetailScaffold(
      title: 'Detail Sales Order',
      nomor: widget.nomor,
      fallbackRoute: '/so',
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onReload: _loadDetail,
      childrenBuilder: (_) => _buildSections(_detail!),
      bottomBuilder: (_) => _buildBottomBar(_detail!, user),
    );
  }

  String _kodeNama(String kode, String nama) =>
      [kode, nama].where((v) => v.isNotEmpty).join(' - ');

  List<Widget> _buildSections(SalesOrderDetailData d) {
    final aplikasi = [
      if (d.sablon) 'Sablon',
      if (d.bordir) 'Bordir',
      if (d.sublim) 'Sublim',
    ].join(', ');
    final komponen = d.komponen.where((k) => k.pakai).toList();

    return [
      _buildHeaderCard(d),
      DetailSectionCard(
        title: 'Customer & Pekerjaan',
        children: [
          DetailCellGrid([
            DetailCell('Nama Pekerjaan', d.nama, fullWidth: true),
            if (d.nama2.isNotEmpty)
              DetailCell('Nama Pekerjaan 2', d.nama2, fullWidth: true),
            DetailCell('Customer', _kodeNama(d.cusKode, d.cusNama)),
            DetailCell('Sales', _kodeNama(d.salKode, d.salNama)),
            DetailCell('Perusahaan', _kodeNama(d.perushKode, d.perushNama)),
            DetailCell('Divisi', d.divisi),
            DetailCell('Cabang', d.cab),
            DetailCell('Workshop', d.workshop.isNotEmpty ? d.workshop : d.cab),
            if (d.spkPpic.isNotEmpty)
              DetailCell('SPK PPIC', d.spkPpic, fullWidth: true),
          ]),
        ],
      ),
      if (d.mapNomor.isNotEmpty ||
          d.penNomor.isNotEmpty ||
          d.repeatNomor.isNotEmpty)
        _buildDocumentsCard(d),
      DetailSectionCard(
        title: 'Harga & Jumlah',
        children: [
          DetailCellGrid([
            DetailCell(
              'Harga Jual',
              FormatHelper.currency(d.harga),
              highlight: true,
            ),
            DetailCell('Harga Riil', FormatHelper.currency(d.hargaRiil)),
          ]),
          const SizedBox(height: 10),
          _buildQtyRow(d),
        ],
      ),
      DetailSectionCard(
        title: 'Spesifikasi Fisik',
        children: [
          DetailCellGrid([
            DetailCell('Jenis Order', _kodeNama(d.joKode, d.joNama)),
            DetailCell('Tipe', d.tipe),
            DetailCell('Bahan / Kain', d.bahan),
            DetailCell('Gramasi', d.gramasi),
            DetailCell(
              'Ukuran / Dimensi',
              d.ukuran.isNotEmpty
                  ? d.ukuran
                  : d.panjang > 0 || d.lebar > 0
                  ? formatDetailDimension(d.panjang, d.lebar)
                  : '',
            ),
            DetailCell('Finishing', d.finishing),
            DetailCell('Aplikasi', aplikasi, fullWidth: true),
          ]),
          if (d.keterangan.isNotEmpty)
            DetailNoteBox('Keterangan', d.keterangan),
        ],
      ),
      DetailSectionCard(
        title: 'Ukuran (Total: ${d.totalSizeQty} pcs)',
        children: [
          if (d.sizes.isEmpty)
            const DetailEmptyText('Tidak ada rincian ukuran.')
          else
            DetailTable(
              headers: const ['Size', 'Qty', 'LD', 'PB'],
              rows: [
                for (final s in d.sizes)
                  [s.size, '${s.qty}', '${s.ld}', '${s.pb}'],
              ],
            ),
        ],
      ),
      DetailSectionCard(
        title: 'Komponen Khusus',
        children: [
          if (komponen.isEmpty)
            const DetailEmptyText('Tidak ada komponen khusus yang dipilih.')
          else
            for (final k in komponen)
              DetailCheckRow(isChecked: true, label: k.nama, note: k.ket),
        ],
      ),
      _buildAlokasiCard(d),
      DetailSectionCard(
        title: 'PO & Persetujuan Customer',
        children: [
          DetailCellGrid([
            DetailCell('Nomor PO', d.nomorPo, copyable: true),
            DetailCell('Tanggal PO', formatDetailDate(d.tglPo)),
            DetailCell('Dateline PO', formatDetailDate(d.datelinePo)),
            DetailCell(
              'ACC Customer',
              d.isAccCustomer
                  ? 'Sudah ACC (${formatDetailDate(d.accTanggal)})'
                  : 'Belum ACC',
              valueColor: d.isAccCustomer
                  ? StatusColors.acc
                  : StatusColors.tolak,
            ),
          ]),
          if (d.ketPo.isNotEmpty) DetailNoteBox('Keterangan PO', d.ketPo),
          const SizedBox(height: 12),
          DetailImagePreview(
            label: 'Bukti ACC',
            imageUrl: d.accImageUrl(),
            zoomTitle: 'Bukti ACC - ${d.nomor}',
            emptyText: 'Belum ada bukti ACC',
            height: 200,
          ),
        ],
      ),
      DetailSectionCard(
        title: 'Desain Produk',
        children: [
          DetailImagePreview(
            label: 'Gambar Desain',
            imageUrl: d.mainImageUrl(),
            zoomTitle: 'Desain SO - ${d.nomor}',
            emptyText: 'Belum ada gambar desain',
            height: 320,
          ),
        ],
      ),
    ];
  }

  Widget _buildHeaderCard(SalesOrderDetailData d) {
    final kepentingan = d.statusKerja.toUpperCase();
    return DetailHeaderCard(
      label: 'Nomor SO',
      nomor: d.nomor,
      status: AppBadge(
        label: d.isClosed ? 'CLOSED' : 'OPEN',
        variant: d.isClosed ? BadgeVariant.danger : BadgeVariant.success,
      ),
      children: [
        const SizedBox(height: 10),
        DetailDatelineBox(dateline: d.dateline, isClosed: d.isClosed),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            AppBadge(
              label: d.statusKerja,
              variant: kepentingan.contains('TOP')
                  ? BadgeVariant.danger
                  : kepentingan.contains('URGENT')
                  ? BadgeVariant.warning
                  : BadgeVariant.primary,
            ),
            if (d.hasSpkPpic)
              const AppBadge(label: 'SPK PPIC', variant: BadgeVariant.primary),
            if (d.isCmoApproved)
              const AppBadge(label: 'CMO ACC', variant: BadgeVariant.success),
            if (d.ngedit.isNotEmpty)
              AppBadge(
                label: 'PIN: ${d.ngedit}',
                variant: d.ngedit == 'ACC'
                    ? BadgeVariant.success
                    : BadgeVariant.warning,
              ),
          ],
        ),
        const SizedBox(height: 12),
        DetailCell('Tanggal Order', formatDetailDate(d.tanggal)),
      ],
    );
  }

  Widget _buildQtyRow(SalesOrderDetailData d) {
    final kurang = d.jumlah - d.jumlahKirim;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: DetailCell('Pesan', '${d.jumlah}')),
        Expanded(child: DetailCell('Kirim', '${d.jumlahKirim}')),
        Expanded(
          child: DetailCell(
            'Kurang',
            '$kurang',
            valueColor: kurang > 0 ? StatusColors.tolak : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsCard(SalesOrderDetailData d) {
    return DetailSectionCard(
      title: 'Dokumen Terkait',
      children: [
        if (d.mapNomor.isNotEmpty)
          DetailDocTile(
            label: 'MAP',
            nomor: d.mapNomor,
            icon: Icons.fact_check_outlined,
            route: '/map/detail/${Uri.encodeComponent(d.mapNomor)}',
          ),
        if (d.penNomor.isNotEmpty)
          DetailDocTile(
            label: d.penId.isNotEmpty
                ? 'Penawaran (ID: ${d.penId})'
                : 'Penawaran',
            nomor: d.penNomor,
            icon: Icons.description_outlined,
            route: '/penawaran/${Uri.encodeComponent(d.penNomor)}',
          ),
        if (d.repeatNomor.isNotEmpty)
          DetailDocTile(
            label: 'Repeat SO',
            nomor: d.repeatNomor,
            icon: Icons.history_rounded,
            route: d.repeatNomor.toUpperCase().startsWith('SO')
                ? '/so/detail/${Uri.encodeComponent(d.repeatNomor)}'
                : null,
          ),
      ],
    );
  }

  Widget _buildAlokasiCard(SalesOrderDetailData d) {
    return DetailSectionCard(
      title: 'Alokasi Pengiriman',
      children: [
        if (d.alokasi.isEmpty)
          const DetailEmptyText('Tidak ada alokasi pengiriman terpisah.')
        else
          for (final (index, a) in d.alokasi.indexed) ...[
            if (index > 0) const Divider(height: 20, color: AppColors.soft),
            DetailCellGrid([
              DetailCell(
                'Tujuan',
                a.toko.isNotEmpty ? a.toko : 'Tujuan #${a.urut}',
              ),
              DetailCell('Qty', '${a.jumlah}', highlight: true),
              DetailCell(
                'Alamat',
                [a.alamat, a.kota].where((v) => v.isNotEmpty).join(', '),
                fullWidth: true,
              ),
              if (a.person.isNotEmpty || a.hp.isNotEmpty)
                DetailCell(
                  'PIC',
                  [a.person, a.hp].where((v) => v.isNotEmpty).join(' • '),
                  fullWidth: true,
                ),
            ]),
          ],
      ],
    );
  }

  Widget _buildBottomBar(SalesOrderDetailData d, UserModel? user) {
    return DetailBottomBar(
      blockedReason: soEditBlockReason(user, d),
      primary: DetailActionButton(
        label: 'Edit SO',
        icon: Icons.edit_rounded,
        filled: true,
        onPressed: () async {
          final refresh = await context.push(
            '/so/edit/${Uri.encodeComponent(d.nomor)}',
          );
          if (refresh == true) _loadDetail();
        },
      ),
      secondary: [
        DetailActionButton(
          label: d.isClosed ? 'Open' : 'Close',
          icon: d.isClosed ? Icons.lock_open : Icons.lock,
          color: d.isClosed ? StatusColors.acc : AppColors.warningText,
          onPressed: _handleToggleClose,
        ),
        DetailActionButton(
          label: 'PIN 5',
          icon: Icons.key,
          onPressed: _handleRequestPin,
        ),
      ],
    );
  }
}
