import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/format_helper.dart';
import '../../models/map_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/map_repository.dart';
import '../../widgets/ui/app_badge.dart';
import '../../widgets/ui/detail_widgets.dart';

class MapDetailScreen extends ConsumerStatefulWidget {
  final String nomor;

  const MapDetailScreen({super.key, required this.nomor});

  @override
  ConsumerState<MapDetailScreen> createState() => _MapDetailScreenState();
}

class _MapDetailScreenState extends ConsumerState<MapDetailScreen> {
  MapDetailData? _detail;
  bool _isLoading = true;
  String? _errorMessage;
  int _imageCandidateIndex = 0;
  bool _isSizeExpanded = false;
  bool _isKomponenExpanded = false;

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

  Future<void> _handleToggleClose() async {
    if (_detail == null) return;
    final nextState = _detail!.isClosed ? 'N' : 'Y';
    final actionLabel = _detail!.isClosed
        ? 'Buka Kembali (Open)'
        : 'Tutup (Close)';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => DetailDialog(
        title: 'Konfirmasi $actionLabel Transaksi',
        message:
            'Apakah Anda yakin ingin melakukan $actionLabel untuk ${_detail!.nomor}?',
        confirmText: actionLabel,
        onConfirm: () => Navigator.pop(ctx, true),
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
      builder: (ctx) => DetailDialog(
        title: 'Pengajuan PIN 5 (Izin Edit MAP)',
        message:
            'Transaksi yang sudah diclose atau periode tutup buku membutuhkan persetujuan manager untuk diedit.',
        controller: alasanController,
        fieldHint: 'Tuliskan alasan mengapa MAP ini perlu diedit...',
        confirmText: 'Kirim Pengajuan',
        onConfirm: () async {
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isManager = ref.watch(authProvider).user?.isManager ?? false;

    return DetailScaffold(
      title: 'Detail MAP',
      nomor: widget.nomor,
      fallbackRoute: '/map',
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onReload: _loadDetail,
      childrenBuilder: (_) => _buildSections(_detail!),
      bottomBuilder: (_) => _buildBottomBar(_detail!, isManager),
    );
  }

  List<Widget> _buildSections(MapDetailData d) {
    return [
      _buildHeaderCard(d),
      DetailSectionCard(
        title: 'Customer & Pekerjaan',
        children: [
          DetailCellGrid([
            DetailCell('Nama Pekerjaan', d.nama, fullWidth: true),
            if (d.nama2.isNotEmpty)
              DetailCell('Nama Pekerjaan 2', d.nama2, fullWidth: true),
            DetailCell(
              'Customer',
              d.cusKode.isNotEmpty ? '${d.cusNama} (${d.cusKode})' : d.cusNama,
            ),
            DetailCell('Sales / PIC', d.salNama),
            if (d.cusPerfect == 'Y')
              const DetailCell(
                'Status Customer',
                'Customer Perfect / Prioritas',
                fullWidth: true,
                valueColor: AppColors.warningText,
              ),
            DetailCell('Perusahaan', d.perushNama),
            DetailCell('Divisi', d.divisi),
            DetailCell(
              'Workshop Produksi',
              [d.cab, d.workshop].where((v) => v.isNotEmpty).join(' • '),
            ),
            if (d.suratJalan.isNotEmpty)
              DetailCell('Surat Jalan', d.suratJalan),
          ]),
        ],
      ),
      if (d.mhNomor.isNotEmpty ||
          d.penNomor.isNotEmpty ||
          d.spkNomor.isNotEmpty ||
          d.spkLama.isNotEmpty)
        _buildDocumentsCard(d),
      DetailSectionCard(
        title: 'Harga & Jumlah',
        children: [
          DetailCellGrid([
            DetailCell(
              'Harga Jual',
              d.harga > 0 ? FormatHelper.currency(d.harga) : '',
            ),
            DetailCell(
              'Harga Riil',
              d.hargaRiil > 0 ? FormatHelper.currency(d.hargaRiil) : '',
            ),
            DetailCell('Jumlah Pesanan', '${d.jumlah} pcs'),
            if (d.rencanaOrder > 0)
              DetailCell('Rencana Produksi', '${d.rencanaOrder} pcs'),
            DetailCell(
              'Total Nominal',
              d.nominal > 0 ? FormatHelper.currency(d.nominal) : '',
              highlight: true,
              fullWidth: true,
            ),
          ]),
        ],
      ),
      DetailSectionCard(
        title: 'Spesifikasi Fisik',
        children: [
          DetailCellGrid([
            DetailCell('Jenis Order', d.joNama),
            DetailCell(
              'Tipe SPK',
              d.tipeSpk.isNotEmpty ? d.tipeSpk : 'Standard',
            ),
            DetailCell('Bahan / Kain', d.bahan),
            DetailCell('Gramasi', d.gramasi),
            DetailCell(
              'Ukuran (p x l)',
              d.panjang > 0 || d.lebar > 0
                  ? formatDetailDimension(d.panjang, d.lebar)
                  : d.ukuran,
            ),
            DetailCell('Finishing', d.finishing),
            if (d.rencanaSize.isNotEmpty)
              DetailCell('Rencana Size', d.rencanaSize, fullWidth: true),
          ]),
          if (d.keterangan.isNotEmpty)
            DetailNoteBox('Keterangan', d.keterangan),
          if (d.catatan.isNotEmpty) DetailNoteBox('Catatan Khusus', d.catatan),
        ],
      ),
      _buildSizeCard(d),
      _buildKomponenCard(d),
      _buildPoAccCard(d),
      _buildDesainCard(d),
      if (d.revisiNo > 0)
        DetailSectionCard(
          title: 'Riwayat Revisi',
          children: [
            DetailCellGrid([
              DetailCell('Revisi', 'Ke-${d.revisiNo}'),
              if (d.tipeRevisi.isNotEmpty)
                DetailCell('Tipe Revisi', d.tipeRevisi),
              DetailCell('Alasan Revisi', d.ketRevisi, fullWidth: true),
            ]),
          ],
        ),
    ];
  }

  Widget _buildHeaderCard(MapDetailData d) {
    return DetailHeaderCard(
      label: 'Nomor MAP',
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
            if (d.statusKerja.toUpperCase() == 'KILAT')
              const AppBadge(
                label: 'KERJA KILAT',
                variant: BadgeVariant.danger,
                icon: Icons.bolt,
              ),
            if (d.isCmoApproved)
              AppBadge(
                label: 'CMO ACC (${d.cmoUser})',
                variant: BadgeVariant.success,
              ),
            AppBadge(
              label: 'BAST: ${d.beritaAcara}',
              variant: d.beritaAcara == 'SUDAH'
                  ? BadgeVariant.success
                  : BadgeVariant.warning,
            ),
            if (d.statusEdit.isNotEmpty)
              AppBadge(
                label: 'Edit: ${d.statusEdit}',
                variant: d.statusEdit == 'ACC'
                    ? BadgeVariant.success
                    : BadgeVariant.warning,
              ),
            if (d.isTutupBuku)
              const AppBadge(label: 'TUTUP BUKU', variant: BadgeVariant.danger),
          ],
        ),
        const SizedBox(height: 12),
        DetailCellGrid([
          DetailCell('Tanggal', formatDetailDate(d.tanggal)),
          if (d.userCreate.isNotEmpty) DetailCell('Dibuat Oleh', d.userCreate),
          if (d.dateCreate.isNotEmpty)
            DetailCell('Waktu Dibuat', formatDetailDate(d.dateCreate)),
        ]),
      ],
    );
  }

  Widget _buildDocumentsCard(MapDetailData d) {
    final isSo = d.spkNomor.toUpperCase().startsWith('SO');
    return DetailSectionCard(
      title: 'Dokumen Terkait',
      children: [
        if (d.mhNomor.isNotEmpty)
          DetailDocTile(
            label: 'Permintaan Harga',
            nomor: d.mhNomor,
            icon: Icons.receipt_long_rounded,
            route: '/permintaan-harga/${Uri.encodeComponent(d.mhNomor)}',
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
        if (d.spkNomor.isNotEmpty)
          DetailDocTile(
            label: isSo ? 'Sales Order' : 'SPK',
            nomor: d.spkNomor,
            icon: Icons.assignment_outlined,
            route: isSo
                ? '/so/detail/${Uri.encodeComponent(d.spkNomor)}'
                : null,
          ),
        if (d.spkLama.isNotEmpty)
          DetailDocTile(
            label: 'MAP / Referensi Lama',
            nomor: d.spkLama,
            icon: Icons.history_rounded,
            route: '/map/detail/${Uri.encodeComponent(d.spkLama)}',
          ),
      ],
    );
  }

  Widget _buildSizeCard(MapDetailData d) {
    final filled = d.sizes
        .where((s) => s.qty > 0 || s.lb > 0 || s.pb > 0)
        .toList();
    final visible = _isSizeExpanded ? d.sizes : filled;
    final canExpand = filled.length < d.sizes.length;

    return DetailSectionCard(
      title: 'Ukuran (Total: ${d.totalSizeQty} pcs)',
      trailing: canExpand ? _buildToggle(_isSizeExpanded, d.sizes.length) : null,
      onHeaderTap: canExpand
          ? () => setState(() => _isSizeExpanded = !_isSizeExpanded)
          : null,
      children: [
        if (visible.isEmpty)
          const DetailEmptyText('Belum ada ukuran yang terisi.')
        else
          DetailTable(
            headers: const ['Size', 'Qty', 'LB (cm)', 'PB (cm)'],
            rows: [
              for (final s in visible)
                [
                  s.size,
                  '${s.qty}',
                  s.lb > 0 ? '${s.lb}' : '-',
                  s.pb > 0 ? '${s.pb}' : '-',
                ],
            ],
          ),
      ],
    );
  }

  Widget _buildKomponenCard(MapDetailData d) {
    final filled = d.komponen
        .where((k) => k.pakai || k.ket.trim().isNotEmpty)
        .toList();
    final visible = _isKomponenExpanded ? d.komponen : filled;
    final canExpand = filled.length < d.komponen.length;

    return DetailSectionCard(
      title: 'Komponen & Aksesoris',
      trailing: canExpand
          ? _buildToggle(_isKomponenExpanded, d.komponen.length)
          : null,
      onHeaderTap: canExpand
          ? () => setState(() => _isKomponenExpanded = !_isKomponenExpanded)
          : null,
      children: [
        if (visible.isEmpty)
          const DetailEmptyText('Belum ada komponen yang dipilih.')
        else
          for (final k in visible)
            DetailCheckRow(isChecked: k.pakai, label: k.nama, note: k.ket),
      ],
    );
  }

  Widget _buildToggle(bool isExpanded, int total) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isExpanded ? 'Ringkas' : 'Semua ($total)',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        Icon(
          isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
          size: 18,
          color: AppColors.primary,
        ),
      ],
    );
  }

  Widget _buildPoAccCard(MapDetailData d) {
    return DetailSectionCard(
      title: 'PO & Persetujuan Customer',
      children: [
        DetailCellGrid([
          DetailCell('Nomor PO', d.nomorPo, copyable: true),
          DetailCell('Tanggal PO', formatDetailDate(d.tglPo)),
          DetailCell(
            'Status PO ACC',
            d.nopoAcc.isNotEmpty ? d.nopoAcc : 'Normal',
            fullWidth: true,
          ),
          DetailCell(
            'ACC Customer',
            d.isAccCustomer ? 'Sudah ACC' : 'Belum ACC',
            valueColor: d.isAccCustomer ? StatusColors.acc : StatusColors.tolak,
          ),
          DetailCell('Tanggal ACC', formatDetailDate(d.accTanggal)),
        ]),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DetailImagePreview(
                label: 'Bukti PO',
                imageUrl: d.poImageUrl(),
                zoomTitle: 'Bukti PO - ${d.nomor}',
                emptyText: 'Belum ada bukti PO',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DetailImagePreview(
                label: 'Bukti ACC',
                imageUrl: d.accImageUrl(),
                zoomTitle: 'Bukti ACC - ${d.nomor}',
                emptyText: 'Belum ada bukti ACC',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesainCard(MapDetailData d) {
    final candidates = d.imageCandidates;
    final index = _imageCandidateIndex;

    return DetailSectionCard(
      title: 'Desain Produk',
      trailing: d.isDesignBaru
          ? AppBadge(
              label: d.isDesignDone ? 'Desain Baru (Selesai)' : 'Desain Baru',
              variant: d.isDesignDone
                  ? BadgeVariant.success
                  : BadgeVariant.warning,
            )
          : null,
      children: [
        DetailImagePreview(
          label: 'Gambar Desain',
          imageUrl: index < candidates.length
              ? candidates[index]
              : d.mainImageUrl(),
          zoomTitle: 'Desain MAP - ${d.nomor}',
          emptyText: 'Belum ada gambar desain',
          height: 320,
          onError: () {
            if (index + 1 >= candidates.length) return;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _imageCandidateIndex == index) {
                setState(() => _imageCandidateIndex = index + 1);
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildBottomBar(MapDetailData d, bool isManager) {
    return DetailBottomBar(
      primary: DetailActionButton(
        label: 'Edit MAP',
        icon: Icons.edit_rounded,
        filled: true,
        onPressed: () async {
          final refresh = await context.push(
            '/map/edit/${Uri.encodeComponent(d.nomor)}',
            extra: d.nomor,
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
        if (isManager)
          DetailActionButton(
            label: d.isCmoApproved ? 'Batal CMO' : 'Approve CMO',
            icon: d.isCmoApproved ? Icons.cancel_outlined : Icons.done_all,
            color: d.isCmoApproved ? StatusColors.tolak : StatusColors.acc,
            onPressed: _handleToggleCmo,
          ),
        DetailActionButton(
          label: 'PIN 5',
          icon: Icons.key,
          onPressed: _handleRequestPin5,
        ),
      ],
    );
  }
}
