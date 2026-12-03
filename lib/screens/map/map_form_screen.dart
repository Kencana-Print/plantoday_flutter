import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/map_model.dart';
import '../../repositories/lookup_repository.dart';
import '../../repositories/map_repository.dart';
import '../../widgets/form_flow_helper.dart';
import '../../widgets/lookup_picker_modal.dart';
import '../../widgets/ui/app_button.dart';
import 'widgets/map_duplikat_dialog.dart';
import 'widgets/map_tab_desain.dart';
import 'widgets/map_tab_spesifikasi.dart';
import 'widgets/map_tab_ukuran.dart';

class MapFormScreen extends ConsumerStatefulWidget {
  final String? nomor;
  final Map<String, dynamic>? initialData;

  const MapFormScreen({super.key, this.nomor, this.initialData});

  @override
  ConsumerState<MapFormScreen> createState() => _MapFormScreenState();
}

class _MapFormScreenState extends ConsumerState<MapFormScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isSaving = false;

  bool get _isEditMode => widget.nomor != null && widget.nomor!.isNotEmpty;

  // Master lookup data
  List<Map<String, String>> _divisiList = [];
  List<Map<String, String>> _joList = [];
  List<Map<String, String>> _pabrikList = [];
  List<String> _kepentinganList = LookupRepository.defaultKepentinganSpk;
  MapSpkInformasi _spkInfo = const MapSpkInformasi();

  // Detail size & komponen
  List<MapSizeItem> _sizes = [];
  List<MapKomponenItem> _komponen = [];

  // Form State
  final Map<String, dynamic> _formData = {};
  bool _wasApprovedOnLoad = false;
  int _formVersion = 0;
  int _currentTabIndex = 0;
  bool _showValidationErrors = false;

  // Files to upload
  Uint8List? _mainImageBytes;
  String? _mainImageName;

  Uint8List? _poImageBytes;
  String? _poImageName;

  Uint8List? _accImageBytes;
  String? _accImageName;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _currentTabIndex != _tabController.index) {
        setState(() => _currentTabIndex = _tabController.index);
      }
    });
    _initDefaultForm();
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  DateTime _todayDateOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  String _todayStr() => DateFormat('yyyy-MM-dd').format(_todayDateOnly());

  void _initDefaultForm({bool applyInitialData = true}) {
    final today = _todayStr();
    _formData.clear();
    _formData.addAll({
      'Nomor': '',
      'Divisi': '1',
      'Status': 'AKTIF',
      'TipeSpk': '',
      'StatusKerja': 'STANDART',
      'PerushKode': '',
      'NamaPerusahaan': '',
      'Tanggal': today,
      'DateLine': today,
      'TglPO': '',
      'NomorPO': '',
      'Penawaran': '',
      'PenawaranId': '',
      'MintaHarga': '',
      'CustKode': '',
      'CustNama': '',
      'SalesKode': '',
      'SalesNama': '',
      'JoKode': '',
      'JenisOrder': '',
      'Nama': '',
      'Nama2': '',
      'Jumlah': 0,
      'Ukuran': '',
      'Panjang': 0.0,
      'Lebar': 0.0,
      'KetUkuran': '',
      'Gramasi': '',
      'Kain': '',
      'Finishing': '',
      'Sablon': 'N',
      'Bordir': 'N',
      'Sublim': 'N',
      'Cab': 'HO-',
      'Workshop': 'HO-',
      'Cab2': '',
      'Workshop2': '',
      'RencanaOrder': 0,
      'HargaJual': 0.0,
      'HargaRiil': 0.0,
      'RencanaSize': '',
      'DesignBaru': 'N',
      'IsRevisi': 'N',
      'RevisiNo': 0,
      'Referensi': '',
      'RevisiNote': '',
      'AccCustomer': 'N',
      'AccTanggal': '',
      'TipeRevisi': 1,
      'Keterangan': '',
      'StatusEdit': '',
      'isTutupBuku': false,
      'nopo_acc': '',
    });

    if (applyInitialData && widget.initialData != null) {
      _formData.addAll(widget.initialData!);
    }
    _formData['Tanggal'] = today;
    _formData['StatusKerja'] = LookupRepository.normalizeKepentingan(
      _formData['StatusKerja']?.toString(),
    );
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    final repo = ref.read(mapRepositoryProvider);
    final lookupRepo = ref.read(lookupRepositoryProvider);

    try {
      final divRes = await repo.getDivisiList();
      final pabRes = await repo.getPabrikList();
      final kepentinganRes = await lookupRepo.getKepentinganSpk();

      if (mounted) {
        setState(() {
          _divisiList = divRes;
          _pabrikList = pabRes;
          _kepentinganList = kepentinganRes;
        });
      }

      if (_isEditMode) {
        final detail = await repo.getDetail(widget.nomor!);
        if (detail != null) {
          final r = detail.raw;
          _formData['Nomor'] = r['mspk_nomor'] ?? widget.nomor;
          _formData['Divisi'] = (r['mspk_divisi'] ?? '1').toString();
          _formData['StatusKerja'] = LookupRepository.normalizeKepentingan(
            r['mspk_statuskerja']?.toString(),
          );
          _formData['TipeSpk'] = r['mspk_tipe'] ?? '';
          _formData['Tanggal'] = _todayStr();
          _formData['DateLine'] = r['DateLine'] ?? '';
          _formData['PerushKode'] = r['mspk_perush_kode'] ?? '';
          _formData['NamaPerusahaan'] = r['perush_nama'] ?? '';
          _formData['CustKode'] = r['mspk_cus_kode'] ?? '';
          _formData['CustNama'] = r['cus_nama'] ?? '';
          _formData['SalesKode'] = r['mspk_sal_kode'] ?? '';
          _formData['SalesNama'] = r['sal_nama'] ?? '';
          _formData['JoKode'] = r['mspk_jo_kode'] ?? '';
          _formData['JenisOrder'] = r['jo_nama'] ?? '';
          _formData['Nama'] = r['mspk_nama'] ?? '';
          _formData['Nama2'] = r['mspk_nama2'] ?? '';
          _formData['Jumlah'] = (r['mspk_jumlah'] as num?)?.toInt() ?? 0;
          _formData['RencanaOrder'] =
              (r['mspk_rencana_order'] as num?)?.toInt() ?? 0;
          _formData['Panjang'] = (r['mspk_panjang'] as num?)?.toDouble() ?? 0.0;
          _formData['Lebar'] = (r['mspk_lebar'] as num?)?.toDouble() ?? 0.0;
          _formData['Ukuran'] = r['mspk_ukuran'] ?? '';
          _formData['KetUkuran'] = r['mspk_ukuran'] ?? '';
          _formData['Kain'] = r['mspk_kain'] ?? '';
          _formData['Gramasi'] = r['mspk_gramasi'] ?? '';
          _formData['Finishing'] = r['mspk_finishing'] ?? '';
          _formData['Sablon'] = r['mspk_sablon'] ?? 'N';
          _formData['Bordir'] = r['mspk_bordir'] ?? 'N';
          _formData['Sublim'] = r['mspk_sublim'] ?? 'N';
          _formData['Cab'] = r['mspk_cab'] ?? 'HO-';
          _formData['Cab2'] = r['mspk_cab2'] ?? '';
          _formData['Workshop'] = r['mspk_workshop'] ?? 'HO-';
          _formData['Workshop2'] = r['mspk_workshop2'] ?? '';
          _formData['NomorPO'] = r['mspk_nomor_po'] ?? '';
          _formData['TglPO'] = r['TglPO'] ?? '';
          _formData['Penawaran'] = r['mspk_pen_nomor'] ?? '';
          _formData['PenawaranId'] = r['mspk_pen_id'] ?? '';
          _formData['MintaHarga'] = r['mspk_mh_nomor'] ?? '';
          _formData['HargaJual'] = (r['mspk_harga'] as num?)?.toDouble() ?? 0.0;
          _formData['HargaRiil'] =
              (r['mspk_hargariil'] as num?)?.toDouble() ?? 0.0;
          _formData['RencanaSize'] = r['mspk_rencana_size'] ?? '';
          _formData['DesignBaru'] = r['mspk_newdesign'] ?? 'N';
          _formData['IsRevisi'] = r['mspk_revisi'] ?? 'N';
          _formData['RevisiNo'] = (r['mspk_revisi_no'] as num?)?.toInt() ?? 0;
          _formData['Referensi'] = r['mspk_referensi'] ?? '';
          _formData['RevisiNote'] = r['mspk_revisi_note'] ?? '';
          _formData['AccCustomer'] = r['mspk_acc_customer'] ?? 'N';
          _formData['AccTanggal'] = r['AccTanggal'] ?? '';
          _formData['Keterangan'] = r['mspk_keterangan'] ?? '';
          _formData['StatusEdit'] = detail.statusEdit;
          _formData['isTutupBuku'] = detail.isTutupBuku;
          _formData['nopo_acc'] = detail.nopoAcc;

          _sizes = detail.sizes;
          _komponen = detail.komponen;
          _wasApprovedOnLoad = _formData['AccCustomer'] == 'Y';
        }
      } else {
        // Init grids for create mode
        final grids = await repo.getInitGrids();
        _sizes = (grids['sizes'] as List<MapSizeItem>?) ?? [];
        _komponen = (grids['komponen'] as List<MapKomponenItem>?) ?? [];

        // Divisi 3 default
        if (_formData['Divisi'] == '3') {
          _formData['PerushKode'] = 'SM';
          _formData['NamaPerusahaan'] = 'Sukiman Setyo Manunggal';
          _formData['CustKode'] = 'DC';
          _formData['CustNama'] = 'KAOSAN DC';
        }
      }

      await _loadJenisOrderAndSpecs(_formData['Divisi']?.toString() ?? '1');
    } catch (e) {
      if (mounted) AppToast.error(context, 'Gagal memuat data awal: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadJenisOrderAndSpecs(String divisi) async {
    final repo = ref.read(mapRepositoryProvider);
    final joRes = await repo.getJenisOrderList(divisi);
    final spkRes = await repo.getSpkInformasi(divisi);

    if (mounted) {
      setState(() {
        _joList = joRes;
        _spkInfo = spkRes;
      });
    }
  }

  void _onFieldChange(String key, dynamic value) {
    if (key == 'Tanggal') return;
    if (key == 'DateLine') {
      final parsed = DateTime.tryParse(value?.toString() ?? '');
      if (parsed == null) return;
      final pickedDate = DateTime(parsed.year, parsed.month, parsed.day);
      if (pickedDate.isBefore(_todayDateOnly())) {
        AppToast.error(context, 'Dateline tidak boleh kurang dari hari ini.');
        return;
      }
    }

    setState(() {
      _formData[key] = value;

      if (key == 'Divisi') {
        final dStr = value.toString();
        _loadJenisOrderAndSpecs(dStr);

        _formData['JoKode'] = '';
        _formData['JenisOrder'] = '';

        if (!dStr.startsWith('4')) {
          _formData['RencanaSize'] = '';
        }

        if (!_isEditMode &&
            dStr.startsWith('3') &&
            (_formData['Referensi']?.toString().isEmpty ?? true)) {
          _formData['PerushKode'] = 'SM';
          _formData['NamaPerusahaan'] = 'Sukiman Setyo Manunggal';
          _formData['CustKode'] = 'DC';
          _formData['CustNama'] = 'KAOSAN DC';
        }

        if (dStr.startsWith('1')) {
          _formData['Gramasi'] = '';
          _formData['Sablon'] = 'N';
          _formData['Bordir'] = 'N';
          _formData['Sublim'] = 'N';
          _formData['RencanaSize'] = '';
        }

        _formVersion++;
      }

      if (key == 'Referensi') {
        if (!_isEditMode && value.toString().trim().isNotEmpty) {
          _formData['IsRevisi'] = 'Y';
        }
      }
    });
  }

  void _syncSizesToKetUkuran() {
    final parts = _sizes
        .where((s) => s.qty > 0)
        .map((s) => '${s.size}=${s.qty}')
        .toList();
    if (parts.isNotEmpty) {
      _formData['KetUkuran'] = parts.join(', ');
      _formData['Ukuran'] = parts.join(', ');
      setState(() {});
      AppToast.success(context, 'Keterangan ukuran berhasil di-update.');
    } else {
      AppToast.warning(context, 'Tidak ada qty size yang diisi.');
    }
  }

  // --- SELECTION PICKERS ---
  Future<void> _pilihPerusahaan() async {
    final res = await showPerusahaanPickerModal(context);
    if (res != null) {
      _onFieldChange('PerushKode', res['kode'] ?? '');
      _onFieldChange('NamaPerusahaan', res['nama'] ?? '');
    }
  }

  Future<void> _pilihSales() async {
    final res = await showSalesPickerModal(context);
    if (res != null) {
      _onFieldChange('SalesKode', res['kode'] ?? '');
      _onFieldChange('SalesNama', res['nama'] ?? '');
    }
  }

  void _applyMintaHargaData(
    String no,
    Map<String, dynamic> res, {
    Map<String, dynamic>? item,
  }) {
    _formData['MintaHarga'] = no;

    final mhNama = res['mh_nama']?.toString() ?? '';
    if (mhNama.isNotEmpty) {
      _formData['Nama'] = mhNama;
      _formData['Nama2'] = mhNama;
    } else if ((item?['Nama']?.toString().isNotEmpty ?? false)) {
      _formData['Nama'] = item!['Nama'];
    }

    if (res['mh_cus_kode']?.toString().isNotEmpty == true) {
      _formData['CustKode'] = res['mh_cus_kode'].toString();
    }
    if (res['cus_nama']?.toString().isNotEmpty == true) {
      _formData['CustNama'] = res['cus_nama'].toString();
    }
    if (res['mh_sal_kode']?.toString().isNotEmpty == true) {
      _formData['SalesKode'] = res['mh_sal_kode'].toString();
    }
    if (res['sal_nama']?.toString().isNotEmpty == true) {
      _formData['SalesNama'] = res['sal_nama'].toString();
    } else if ((_formData['SalesNama']?.toString().isEmpty ?? true) &&
        item?['Sales'] != null) {
      _formData['SalesNama'] = item!['Sales'];
    }

    final divVal = res['mh_divisi'] ?? item?['DivisiKode'];
    if (divVal != null && divVal.toString().isNotEmpty) {
      _formData['Divisi'] = divVal.toString();
    }
    final isSpanduk = _formData['Divisi'].toString().startsWith('1');

    if (res['mh_kain']?.toString().isNotEmpty == true) {
      _formData['Kain'] = res['mh_kain'].toString();
    }
    final p = (res['mh_panjang'] as num?)?.toDouble() ?? 0.0;
    if (p > 0) _formData['Panjang'] = p;
    final l = (res['mh_lebar'] as num?)?.toDouble() ?? 0.0;
    if (l > 0) _formData['Lebar'] = l;

    if (res['mh_ukuran']?.toString().isNotEmpty == true) {
      _formData['Ukuran'] = res['mh_ukuran'].toString();
      _formData['KetUkuran'] = res['mh_ukuran'].toString();
    }
    if (!isSpanduk && res['mh_gramasi']?.toString().isNotEmpty == true) {
      _formData['Gramasi'] = res['mh_gramasi'].toString();
    }
    if (res['mh_finishing']?.toString().isNotEmpty == true) {
      _formData['Finishing'] = res['mh_finishing'].toString();
    }
    if (res['mh_ket']?.toString().isNotEmpty == true) {
      _formData['Keterangan'] = res['mh_ket'].toString();
    }

    final qty =
        (res['mh_jmlorder'] as num?)?.toInt() ??
        (item?['QtyOrder'] as num?)?.toInt() ??
        0;
    if (qty > 0) {
      _formData['Jumlah'] = qty;
      _formData['RencanaOrder'] = qty;
    }

    final kalk = (res['mh_harga_kalkulasi'] as num?)?.toDouble() ?? 0.0;
    final hrg = (res['mh_harga'] as num?)?.toDouble() ?? 0.0;
    final itemHrg = (item?['Harga'] as num?)?.toDouble() ?? 0.0;
    final harga = kalk > 0 ? kalk : (hrg > 0 ? hrg : itemHrg);
    if (harga > 0) {
      _formData['HargaJual'] = harga;
    }
  }

  Future<void> _pilihMintaHarga() async {
    final item = await showMintaHargaPickerModal(
      context,
      custKode: _formData['CustKode']?.toString(),
    );
    if (item == null || !mounted) return;

    final no = item['Nomor']?.toString().trim() ?? '';
    if (no.isEmpty) return;

    final repo = ref.read(mapRepositoryProvider);
    final res = await repo.loadMintaHarga(no);
    if (!mounted) return;

    if (res == null) {
      AppToast.error(context, 'Gagal memuat detail Minta Harga $no.');
      return;
    }

    setState(() {
      _applyMintaHargaData(no, res, item: item);
      _formVersion++;
    });

    await _loadJenisOrderAndSpecs(_formData['Divisi']?.toString() ?? '1');
    if (mounted) {
      AppToast.success(context, 'Data Minta Harga $no berhasil dimuat.');
    }
  }

  Future<void> _pilihReferensiMap() async {
    final item = await showMapPickerModal(
      context,
      cusKode: _formData['CustKode']?.toString(),
      divisi: _formData['Divisi']?.toString(),
      includeClosed: true,
      title: 'Pilih Referensi MAP Lama',
    );
    if (item == null || !mounted) return;

    final no = item['Nomor']?.toString().trim() ?? '';
    if (no.isEmpty) return;

    setState(() {
      _formData['Referensi'] = no;
      _formData['IsRevisi'] = 'Y';
      if ((_formData['Nama']?.toString().isEmpty ?? true) &&
          item['Nama'] != null) {
        _formData['Nama'] = item['Nama'];
      }
      if ((_formData['Kain']?.toString().isEmpty ?? true) &&
          item['Bahan'] != null) {
        _formData['Kain'] = item['Bahan'];
      }
      if ((_formData['Ukuran']?.toString().isEmpty ?? true) &&
          item['Ukuran'] != null) {
        _formData['Ukuran'] = item['Ukuran'];
      }
      _formVersion++;
    });
    AppToast.success(context, 'Referensi MAP $no dipilih.');
  }

  Future<void> _pilihPenawaran() async {
    final item = await showPenawaranPickerModal(
      context,
      custKode: _formData['CustKode']?.toString(),
    );
    if (item == null || !mounted) return;

    final penNomor = item['pen_nomor']?.toString().trim() ?? '';
    if (penNomor.isEmpty) return;

    final mhNomor = item['Minta']?.toString().trim() ?? '';
    Map<String, dynamic>? mhRes;
    if (mhNomor.isNotEmpty) {
      final repo = ref.read(mapRepositoryProvider);
      mhRes = await repo.loadMintaHarga(mhNomor);
      if (!mounted) return;
    }

    setState(() {
      _formData['Penawaran'] = penNomor;
      _formData['PenawaranId'] = item['id']?.toString() ?? '';

      if (mhNomor.isNotEmpty) {
        if (mhRes != null) {
          _applyMintaHargaData(mhNomor, mhRes);
        } else {
          _formData['MintaHarga'] = mhNomor;
        }
      }

      if ((_formData['CustKode']?.toString().isEmpty ?? true) &&
          item['pen_cus_kode'] != null) {
        _formData['CustKode'] = item['pen_cus_kode'].toString();
        _formData['CustNama'] = item['cus_nama']?.toString() ?? '';
      }
      if ((_formData['SalesKode']?.toString().isEmpty ?? true) &&
          (item['pen_sal_kode']?.toString().isNotEmpty ?? false)) {
        _formData['SalesKode'] = item['pen_sal_kode'].toString();
        _formData['SalesNama'] = item['sal_nama']?.toString() ?? '';
      }
      if (mhRes == null &&
          (item['pen_divisi']?.toString().isNotEmpty ?? false)) {
        _formData['Divisi'] = item['pen_divisi'].toString();
      }
      if (item['Nama'] != null && item['Nama'].toString().isNotEmpty) {
        _formData['Nama'] = item['Nama'];
        if (_formData['Nama2']?.toString().isEmpty ?? true) {
          _formData['Nama2'] = item['Nama'];
        }
      }
      if (item['Bahan'] != null && item['Bahan'].toString().isNotEmpty) {
        _formData['Kain'] = item['Bahan'];
      }
      if (item['Ukuran'] != null && item['Ukuran'].toString().isNotEmpty) {
        _formData['Ukuran'] = item['Ukuran'];
        if (_formData['KetUkuran']?.toString().isEmpty ?? true) {
          _formData['KetUkuran'] = item['Ukuran'];
        }
      }
      final qty = (item['Qty'] as num?)?.toInt() ?? 0;
      if (qty > 0) {
        _formData['Jumlah'] = qty;
        if (((_formData['RencanaOrder'] as num?)?.toInt() ?? 0) <= 0) {
          _formData['RencanaOrder'] = qty;
        }
      }
      final harga = (item['Harga'] as num?)?.toDouble() ?? 0.0;
      if (harga > 0) {
        _formData['HargaJual'] = harga;
      }
      _formVersion++;
    });

    await _loadJenisOrderAndSpecs(_formData['Divisi']?.toString() ?? '1');
    if (mounted) {
      AppToast.success(
        context,
        mhNomor.isNotEmpty
            ? 'Penawaran $penNomor & MH $mhNomor berhasil dimuat.'
            : 'Penawaran $penNomor berhasil dikaitkan.',
      );
    }
  }

  // --- RANTAI 10 VALIDASI PRE-SAVE ---
  Future<void> _validateAndSave({bool skipPoCheck = false}) async {
    setState(() {
      _showValidationErrors = true;
      _formData['Tanggal'] = _todayStr();
    });

    final datelineStr = _formData['DateLine']?.toString().trim() ?? '';
    final datelineParsed = DateTime.tryParse(datelineStr);
    if (datelineParsed == null) {
      AppToast.error(context, 'Dateline wajib diisi.');
      _tabController.animateTo(0);
      return;
    }
    final datelineOnly = DateTime(
      datelineParsed.year,
      datelineParsed.month,
      datelineParsed.day,
    );
    if (datelineOnly.isBefore(_todayDateOnly())) {
      AppToast.error(context, 'Dateline tidak boleh kurang dari hari ini.');
      _tabController.animateTo(0);
      return;
    }

    // 1. Status Edit
    if (_isEditMode) {
      final status =
          _formData['StatusEdit']?.toString().trim().toUpperCase() ?? '';
      if (status == 'WAIT' || status == 'TOLAK') {
        AppToast.error(
          context,
          status == 'WAIT'
              ? 'Pengajuan PIN 5 masih menunggu approval (WAIT). Simpan dikunci.'
              : 'Pengajuan PIN 5 ditolak (TOLAK). Simpan dikunci.',
        );
        return;
      }
      if (_formData['isTutupBuku'] == true && status != 'ACC') {
        AppToast.error(
          context,
          'Periode transaksi sudah ditutup buku. Ajukan PIN 5 terlebih dahulu.',
        );
        return;
      }
    }

    // 2. Perusahaan
    if (_formData['PerushKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Perusahaan harus diisi.');
      _tabController.animateTo(0);
      return;
    }

    final isDivisi3 = (_formData['Divisi']?.toString() ?? '').startsWith('3');
    final isDivisi4 = (_formData['Divisi']?.toString() ?? '').startsWith('4');

    // 3. Rencana Size (Divisi 4)
    if (isDivisi4 &&
        (_formData['RencanaSize']?.toString().trim().isEmpty ?? true)) {
      AppToast.error(context, 'Rencana Size wajib dipilih.');
      _tabController.animateTo(0);
      return;
    }

    // 4. Persetujuan Customer (ACC) - Bypass Divisi 3
    if (!_isEditMode) {
      if (!isDivisi3) {
        if (_formData['AccCustomer'] != 'Y') {
          AppToast.error(
            context,
            'Customer belum menyetujui pesanan ini. MAP tidak bisa disimpan.',
          );
          _tabController.animateTo(1);
          return;
        }
        if (_formData['AccTanggal']?.toString().trim().isEmpty ?? true) {
          AppToast.error(context, 'Tanggal persetujuan customer wajib diisi.');
          _tabController.animateTo(1);
          return;
        }
        if (_accImageBytes == null) {
          AppToast.error(
            context,
            'Bukti screenshot persetujuan customer wajib diupload.',
          );
          _tabController.animateTo(1);
          return;
        }
      }
    } else if (!_wasApprovedOnLoad) {
      if (!isDivisi3 && _formData['AccCustomer'] == 'Y') {
        if (_formData['AccTanggal']?.toString().trim().isEmpty ?? true) {
          AppToast.error(context, 'Tanggal persetujuan customer wajib diisi.');
          _tabController.animateTo(1);
          return;
        }
        if (_accImageBytes == null) {
          AppToast.error(
            context,
            'Bukti screenshot persetujuan customer wajib diupload.',
          );
          _tabController.animateTo(1);
          return;
        }
      }
    }

    // 5. Nomor PO (Bypass Divisi 3)
    if (!isDivisi3 &&
        (_formData['NomorPO']?.toString().trim().isEmpty ?? true) &&
        !skipPoCheck &&
        _formData['nopo_acc'] != 'ACC') {
      _showNoPoConfirmDialog();
      return;
    }

    // 6. Workshop Cabang
    if (_formData['Cab']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Kode Workshop MAP wajib diisi.');
      _tabController.animateTo(0);
      return;
    }

    // 7. Nama Pekerjaan
    if (_formData['Nama']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Nama Pekerjaan wajib diisi.');
      _tabController.animateTo(0);
      return;
    }

    // 8. Jenis Order
    if (_formData['JoKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Jenis Order wajib diisi.');
      _tabController.animateTo(0);
      return;
    }

    // 9. Tipe Memo (Divisi 3 & 4)
    if ((isDivisi3 || isDivisi4) &&
        (_formData['TipeSpk']?.toString().trim().isEmpty ?? true)) {
      AppToast.error(
        context,
        'Tipe Memo (Premium/Medium) wajib diisi untuk divisi ini.',
      );
      _tabController.animateTo(0);
      return;
    }

    // 9b. Ukuran Panjang & Lebar (Divisi 5)
    final isDivisi5 = (_formData['Divisi']?.toString() ?? '').startsWith('5');
    if (isDivisi5) {
      final p = (_formData['Panjang'] as num?)?.toDouble() ?? 0.0;
      final l = (_formData['Lebar'] as num?)?.toDouble() ?? 0.0;
      if (p <= 0 || l <= 0) {
        AppToast.error(
          context,
          'Ukuran Panjang dan Lebar wajib diisi untuk Divisi MMT.',
        );
        _tabController.animateTo(0);
        return;
      }
    }

    // 10. Cek Duplikat Nama Pekerjaan (Async ke API)
    try {
      final repo = ref.read(mapRepositoryProvider);
      final duplikats = await repo.checkDuplikatNama(
        nama: _formData['Nama'].toString(),
        divisi: _formData['Divisi'].toString().substring(0, 1),
        cusKode: _formData['CustKode'].toString(),
        excludeNomor: _isEditMode ? (_formData['Nomor'] ?? '') : '',
      );

      if (duplikats.isNotEmpty) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => MapDuplikatDialog(
            nama: _formData['Nama'].toString(),
            duplikats: duplikats,
            onConfirm: () => _executeSave(),
          ),
        );
        return;
      }
    } catch (_) {
      // Jika cek duplikat gagal, bypass dan lanjut save
    }

    await _executeSave();
  }

  void _showNoPoConfirmDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFD97706),
              size: 22,
            ),
            SizedBox(width: 8),
            Text(
              'Nomor PO Belum Diisi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF334155),
              height: 1.4,
            ),
            children: [
              TextSpan(text: 'MAP tetap bisa disimpan, tapi akan berstatus '),
              TextSpan(
                text: 'PASIF',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFD97706),
                ),
              ),
              TextSpan(
                text:
                    ' sampai disetujui (Approve MAP Tanpa Nomor PO).\n\nLanjutkan simpan tanpa Nomor PO?',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          AppButton(
            text: 'Lanjutkan',
            height: 40,
            onPressed: () {
              Navigator.pop(ctx);
              _validateAndSave(skipPoCheck: true);
            },
          ),
        ],
      ),
    );
  }

  // --- SAVE EXECUTION ---
  Future<void> _executeSave() async {
    setState(() => _isSaving = true);
    final repo = ref.read(mapRepositoryProvider);

    try {
      // 1. Prepare payload JSON
      final payload = Map<String, dynamic>.from(_formData);
      payload['Sizes'] = _sizes.map((s) => s.toJson()).toList();
      payload['Komponen'] = _komponen.map((k) => k.toJson()).toList();

      // 2. Submit form JSON
      final res = await repo.saveMap(payload);
      if (!res.success) {
        throw Exception(res.message);
      }

      final savedNomor = res.nomor ?? _formData['Nomor']?.toString() ?? '';
      final rawCab = _formData['Cab']?.toString().trim() ?? '';
      final cab = rawCab.isNotEmpty ? rawCab : 'HO-';

      // 3. Upload file attachments (if picked)
      String? accUploadError;
      final List<String> otherUploadErrors = [];

      if (_mainImageBytes != null) {
        final up = await repo.uploadAttachment(
          bytes: _mainImageBytes!,
          filename: _mainImageName ?? '$savedNomor.jpg',
          mapNomor: savedNomor,
          cabang: cab,
          type: 'MAIN',
        );
        if (!up.success) otherUploadErrors.add('Desain (${up.message})');
      }

      if (_poImageBytes != null) {
        final up = await repo.uploadAttachment(
          bytes: _poImageBytes!,
          filename: _poImageName ?? '$savedNomor-po.jpg',
          mapNomor: savedNomor,
          cabang: cab,
          type: 'PO',
        );
        if (!up.success) otherUploadErrors.add('PO (${up.message})');
      }

      if (_accImageBytes != null) {
        final up = await repo.uploadAttachment(
          bytes: _accImageBytes!,
          filename: _accImageName ?? '$savedNomor-acc.jpg',
          mapNomor: savedNomor,
          cabang: cab,
          type: 'ACC',
        );
        if (!up.success) accUploadError = up.message;
      }

      if (!mounted) return;
      if (accUploadError != null) {
        AppToast.error(
          context,
          'MAP $savedNomor tersimpan, TAPI bukti persetujuan customer GAGAL terupload: $accUploadError. Mohon buka ulang & upload ulang buktinya.',
        );
      } else if (otherUploadErrors.isNotEmpty) {
        AppToast.warning(
          context,
          'MAP $savedNomor tersimpan, namun upload lampiran gagal: ${otherUploadErrors.join(', ')}',
        );
      } else {
        AppToast.success(context, 'MAP $savedNomor berhasil disimpan.');
      }
      context.pop(true);
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Gagal menyimpan: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final missingFields = getMapMissingFields(
      _formData,
      isEditMode: _isEditMode,
      wasApprovedOnLoad: _wasApprovedOnLoad,
      hasAccImage: _accImageBytes != null,
    );
    final invalidFields = _showValidationErrors
        ? missingFields.map((e) => e.fieldKey).toSet()
        : const <String>{};
    final tab0Missing = missingFields.where((e) => e.tabIndex == 0).length;
    final tab1Missing = missingFields.where((e) => e.tabIndex == 1).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isEditMode ? 'Edit Memo Approval' : 'Buat MAP',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _isEditMode
                  ? 'No. MAP: ${_formData['Nomor'] ?? widget.nomor ?? '-'}'
                  : 'Nomor dibuat otomatis oleh sistem',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF0F172A),
            size: 18,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/map');
            }
          },
        ),
        actions: [
          if (!_isEditMode)
            TextButton.icon(
              onPressed: _isLoading || _isSaving ? null : _resetIsian,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 16,
                color: Color(0xFFDC2626),
              ),
              label: const Text(
                'Reset',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ResponsiveContainer(
              maxWidth: 800,
              child: Column(
                children: [
                  if (_isEditMode &&
                      ((_formData['StatusEdit']?.toString().isNotEmpty ??
                              false) ||
                          _formData['isTutupBuku'] == true))
                    Pin5StatusBanner(
                      status: _formData['StatusEdit']?.toString() ?? '',
                      isTutupBuku: _formData['isTutupBuku'] == true,
                    ),
                  _buildStepperBar(
                    tab0Done: tab0Missing == 0,
                    tab1Done: tab1Missing == 0,
                    tab2Done:
                        _mainImageBytes != null ||
                        _formData['DesignBaru'] == 'Y',
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        MapTabSpesifikasi(
                          form: _formData,
                          isEdit: _isEditMode,
                          formVersion: _formVersion,
                          invalidFields: invalidFields,
                          divisiList: _divisiList,
                          joList: _joList,
                          pabrikList: _pabrikList,
                          kepentinganList: _kepentinganList,
                          spkInfo: _spkInfo,
                          onSelectPerusahaan: _pilihPerusahaan,
                          onSelectSales: _pilihSales,
                          onSelectReferensiMap: _pilihReferensiMap,
                          onSelectMintaHarga: _pilihMintaHarga,
                          onSelectPenawaran: _pilihPenawaran,
                          onClearPenawaran: () {
                            setState(() {
                              _formData['Penawaran'] = '';
                              _formData['PenawaranId'] = '';
                              _formVersion++;
                            });
                          },
                          onChange: _onFieldChange,
                        ),
                        MapTabUkuran(
                          key: ValueKey('map_tab_ukuran_$_formVersion'),
                          sizes: _sizes,
                          komponen: _komponen,
                          onSyncToKetUkuran: _syncSizesToKetUkuran,
                          onStateChange: () => setState(() {}),
                          form: _formData,
                          isEdit: _isEditMode,
                          invalidFields: invalidFields,
                          poImageBytes: _poImageBytes,
                          poImageName: _poImageName,
                          accImageBytes: _accImageBytes,
                          accImageName: _accImageName,
                          onPickPoFile: (bytes, filename) {
                            setState(() {
                              _poImageBytes = bytes;
                              _poImageName = filename;
                            });
                          },
                          onPickAccBukti: (bytes, filename) {
                            setState(() {
                              _accImageBytes = bytes;
                              _accImageName = filename;
                            });
                          },
                          onChange: _onFieldChange,
                        ),
                        MapTabDesain(
                          form: _formData,
                          isEdit: _isEditMode,
                          mainImageBytes: _mainImageBytes,
                          mainImageName: _mainImageName,
                          onChange: _onFieldChange,
                          onPickMainImage: (bytes, filename) {
                            setState(() {
                              _mainImageBytes = bytes;
                              _mainImageName = filename;
                            });
                          },
                          onClearMainImage: () {
                            setState(() {
                              _mainImageBytes = null;
                              _mainImageName = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: _isLoading
          ? null
          : _buildStickyFooter(missingFields: missingFields),
    );
  }

  Future<void> _resetIsian() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset?'),
        content: const Text(
          'Semua isian form MAP akan dikosongkan dan dikembalikan ke awal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _initDefaultForm(applyInitialData: false);
      _mainImageBytes = null;
      _mainImageName = null;
      _poImageBytes = null;
      _poImageName = null;
      _accImageBytes = null;
      _accImageName = null;
      _wasApprovedOnLoad = false;
      _showValidationErrors = false;
      _currentTabIndex = 0;
      _formVersion++;
      _isLoading = true;
    });
    _tabController.animateTo(0);

    try {
      final repo = ref.read(mapRepositoryProvider);
      final grids = await repo.getInitGrids();
      if (mounted) {
        _sizes = (grids['sizes'] as List<MapSizeItem>?) ?? [];
        _komponen = (grids['komponen'] as List<MapKomponenItem>?) ?? [];
      }
      await _loadJenisOrderAndSpecs('1');
      if (mounted) {
        AppToast.success(context, 'Isian MAP berhasil direset');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Gagal reset form MAP: $e');
    } finally {
      if (mounted) {
        setState(() {
          _formVersion++;
          _isLoading = false;
        });
      }
    }
  }

  void _goToTab(int idx) {
    if (_currentTabIndex != idx) {
      setState(() => _currentTabIndex = idx);
    }
    _tabController.animateTo(idx);
  }

  void _showMissingSheet(List<FormCheckItem> missingFields) {
    const tabNames = ['MAP', 'Lain-lain & ACC', 'Desain'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${missingFields.length} Form Belum Diisi',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: missingFields.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final item = missingFields[idx];
                      final tabTitle = item.tabIndex < tabNames.length
                          ? tabNames[item.tabIndex]
                          : 'Tab ${item.tabIndex + 1}';
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Navigator.pop(ctx);
                          _goToTab(item.tabIndex);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.circle,
                                size: 8,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              Text(
                                tabTitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStickyFooter({required List<FormCheckItem> missingFields}) {
    final missingCount = missingFields.length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -3),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (missingCount > 0)
                    InkWell(
                      onTap: () => _showMissingSheet(missingFields),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '$missingCount form belum diisi',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                            const Text(
                              'Lihat',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isSmallScreen = constraints.maxWidth < 360;
                      if (_currentTabIndex == 0) {
                        return AppButton(
                          text: isSmallScreen ? 'Lain-lain ➔' : 'Lain-lain ➔',
                          width: double.infinity,
                          height: 44,
                          onPressed: _isSaving ? null : () => _goToTab(1),
                        );
                      }

                      final backLabel = _currentTabIndex == 1
                          ? (isSmallScreen ? 'MAP' : 'MAP')
                          : (isSmallScreen ? 'Lain-lain' : 'Lain-lain');
                      final prevTab = _currentTabIndex - 1;

                      return Row(
                        children: [
                          Expanded(
                            flex: isSmallScreen ? 5 : 4,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                  horizontal: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                              ),
                              onPressed: _isSaving
                                  ? null
                                  : () => _goToTab(prevTab),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 16,
                                color: Color(0xFF475569),
                              ),
                              label: Text(
                                backLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF475569),
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: isSmallScreen ? 7 : 6,
                            child: _currentTabIndex == 1
                                ? AppButton(
                                    text: isSmallScreen
                                        ? 'Ke Desain ➔'
                                        : 'Lanjut ke Desain ➔',
                                    height: 44,
                                    onPressed: _isSaving
                                        ? null
                                        : () => _goToTab(2),
                                  )
                                : AppButton(
                                    text: _isEditMode
                                        ? 'Simpan Perubahan'
                                        : 'Simpan MAP',
                                    icon: Icons.send_rounded,
                                    isLoading: _isSaving,
                                    height: 44,
                                    onPressed: () => _validateAndSave(),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperBar({
    required bool tab0Done,
    required bool tab1Done,
    required bool tab2Done,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _buildStepItem(
            1,
            'MAP',
            _currentTabIndex == 0,
            tab0Done,
            () => _goToTab(0),
          ),
          _buildStepLine(_currentTabIndex >= 1),
          _buildStepItem(
            2,
            'Lain-lain & ACC',
            _currentTabIndex == 1,
            tab1Done,
            () => _goToTab(1),
          ),
          _buildStepLine(_currentTabIndex >= 2),
          _buildStepItem(
            3,
            'Desain',
            _currentTabIndex == 2,
            tab2Done,
            () => _goToTab(2),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem(
    int step,
    String label,
    bool isActive,
    bool isDone,
    VoidCallback onTap,
  ) {
    final showCheck = !isActive && isDone;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: showCheck
                    ? const Color(0xFF10B981)
                    : (isActive ? AppColors.primary : const Color(0xFFF1F5F9)),
                border: Border.all(
                  color: isActive || showCheck
                      ? Colors.transparent
                      : const Color(0xFFCBD5E1),
                ),
              ),
              alignment: Alignment.center,
              child: showCheck
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : Text(
                      '$step',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: isActive
                            ? Colors.white
                            : const Color(0xFF64748B),
                      ),
                    ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w900 : FontWeight.w700,
                color: isActive
                    ? AppColors.primary
                    : (showCheck
                          ? const Color(0xFF0F172A)
                          : const Color(0xFF64748B)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepLine(bool isPassed) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        color: isPassed ? AppColors.primary : const Color(0xFFE2E8F0),
      ),
    );
  }
}
