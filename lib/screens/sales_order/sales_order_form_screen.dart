import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/document_edit_access.dart';
import '../../core/utils/responsive_helper.dart';
import '../../models/map_model.dart';
import '../../models/sales_order_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/lookup_repository.dart';
import '../../repositories/sales_order_repository.dart';
import '../../widgets/form_flow_helper.dart';
import '../../widgets/lookup_picker_modal.dart';
import '../../widgets/ui/app_button.dart';
import 'widgets/sales_order_tab_alokasi.dart';
import 'widgets/sales_order_tab_desain.dart';
import 'widgets/sales_order_tab_spesifikasi.dart';
import 'widgets/sales_order_tab_ukuran.dart';

class SalesOrderFormScreen extends ConsumerStatefulWidget {
  final String? nomor;
  final Map<String, dynamic>? initialData;

  const SalesOrderFormScreen({super.key, this.nomor, this.initialData});

  @override
  ConsumerState<SalesOrderFormScreen> createState() =>
      _SalesOrderFormScreenState();
}

class _SalesOrderFormScreenState extends ConsumerState<SalesOrderFormScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isSaving = false;

  bool get _isEditMode => widget.nomor != null && widget.nomor!.isNotEmpty;

  // Master lookups
  List<Map<String, String>> _divisiList = [];
  List<Map<String, String>> _joList = [];
  List<Map<String, String>> _pabrikList = [];

  List<String> _kepentinganList = LookupRepository.defaultKepentinganSpk;
  MapSpkInformasi _spkInfo = const MapSpkInformasi();

  // Detail size, komponen, alokasi
  List<SalesOrderSizeItem> _sizes = [];
  List<SalesOrderKomponenItem> _komponen = [];
  List<SalesOrderAlokasiItem> _alokasi = [];

  // Form State
  final Map<String, dynamic> _formData = {};
  bool _wasApprovedOnLoad = false;
  int _formVersion = 0;
  int _currentTabIndex = 0;
  bool _showValidationErrors = false;
  bool _isMapLocked = false;
  bool _isSjMemoLocked = false;
  bool _isSalesLocked = false; // true kalau user bukan manager, field diblokir

  // File uploads
  Uint8List? _mainImageBytes;
  String? _mainImageName;

  Uint8List? _accImageBytes;
  String? _accImageName;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _currentTabIndex != _tabController.index) {
        setState(() => _currentTabIndex = _tabController.index);
      }
    });
    _initDefaultForm();
    _loadInitialData();
    _applySalesFromCurrentUser();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _initDefaultForm({bool applyInitialData = true}) {
    _formData.clear();
    _formData.addAll({
      'Nomor': '',
      // Sengaja kosong agar user sadar belum mengisinya.
      'Tanggal': '',
      'Dateline': '',
      'Divisi': '1',
      'StatusKerja': 'STANDART',
      'Tipe': '',
      'PerushKode': '',
      'NamaPerusahaan': '',
      'CustKode': '',
      'CustNama': '',
      'SalesKode': '',
      'SalesNama': '',
      'JoKode': '',
      'JenisOrder': '',
      'Nama': '',
      'Nama2': '',
      'Jumlah': 1,
      'Ukuran': '',
      'Panjang': 0.0,
      'Lebar': 0.0,
      'Kain': '',
      'Gramasi': '',
      'Finishing': '',
      'Sablon': 'N',
      'Bordir': 'N',
      'Sublim': 'N',
      'BahanPakai': 'Y',
      'StandarUkuran': 'KENCANA',
      'VarianUkuran': 'LENGAN_PENDEK',
      'WarnaBadan': '',
      'WarnaLengan': '',
      'WarnaLain': '',
      'Cab': 'HO-',
      'Workshop': 'HO-',
      'Harga': 0.0,
      'HargaRiil': 0.0,
      'NomorPO': '',
      'TglPO': '',
      'DatelinePO': '',
      'AccCustomer': 'N',
      'AccTanggal': '',
      'Memo': '',
      'NomorMemo': '',
      'Repeat': '',
      'NoPenawaran': '',
      'PenawaranId': '',
      'Keterangan': '',
      'StatusEdit': '',
      'IsInvoiced': 0,
      'HasApprovedInvoice': false,
      'isTutupBuku': false,
      'HasSpkPpic': 0,
      'SpkPpic': '',
      'SpkPpicClose': 0,
      'HasApprovedUbah': false,
      'nopo_acc': '',
      'KepentinganAcc': '',
      'Aktif': 'Y',
      'NewDesign': 'N',
      'InvDc': '',
      'JmlInvDc': 0,
      'MapAccCustomer': 'N',
      'MapAccTanggal': '',
    });

    if (applyInitialData && widget.initialData != null) {
      _formData.addAll(widget.initialData!);
    }
    _formData['StatusKerja'] = LookupRepository.normalizeKepentingan(
      _formData['StatusKerja']?.toString(),
    );
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    final repo = ref.read(salesOrderRepositoryProvider);

    try {
      final lookupRepo = ref.read(lookupRepositoryProvider);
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
          final blocked = soEditBlockReason(
            ref.read(authProvider).user,
            detail,
          );
          if (blocked != null) {
            if (!mounted) return;
            AppToast.warning(context, 'Tidak bisa diedit: $blocked');
            context.canPop() ? context.pop() : context.go('/so');
            return;
          }
          final h = detail.header;
          _formData['Nomor'] = detail.nomor.isNotEmpty
              ? detail.nomor
              : widget.nomor;
          _formData['Tanggal'] = detail.tanggal;
          _formData['Dateline'] = detail.dateline;
          _formData['Divisi'] = (h['spk_divisi'] ?? h['so_divisi'] ?? '1')
              .toString();
          _formData['StatusKerja'] = LookupRepository.normalizeKepentingan(
            detail.statusKerja,
          );
          _formData['Tipe'] = detail.tipe;
          _formData['PerushKode'] = detail.perushKode;
          _formData['NamaPerusahaan'] = detail.perushNama;
          _formData['CustKode'] = detail.cusKode;
          _formData['CustNama'] = detail.cusNama;
          _formData['SalesKode'] = detail.salKode;
          _formData['SalesNama'] = detail.salNama;
          _formData['JoKode'] = detail.joKode;
          _formData['JenisOrder'] = detail.joNama;
          _formData['Nama'] = detail.nama;
          _formData['Nama2'] = detail.nama2;
          _formData['Jumlah'] = detail.jumlah;
          _formData['Ukuran'] = detail.ukuran;
          _formData['Panjang'] = detail.panjang;
          _formData['Lebar'] = detail.lebar;
          _formData['Kain'] = detail.bahan;
          _formData['Gramasi'] = detail.gramasi;
          _formData['Finishing'] = detail.finishing;
          _formData['Sablon'] = detail.sablon ? 'Y' : 'N';
          _formData['Bordir'] = detail.bordir ? 'Y' : 'N';
          _formData['Sublim'] = detail.sublim ? 'Y' : 'N';
          _formData['BahanPakai'] = detail.bahanPakai;
          _formData['StandarUkuran'] = detail.standarUkuran;
          _formData['VarianUkuran'] = detail.varianUkuran;
          _formData['WarnaBadan'] = detail.warnaBadan;
          _formData['WarnaLengan'] = detail.warnaLengan;
          _formData['WarnaLain'] = detail.warnaLain;
          _formData['Cab'] = detail.cab.isNotEmpty ? detail.cab : 'HO-';
          _formData['ImageUrl'] = detail.mainImageUrl();
          _formData['AccImageUrl'] = detail.accImageUrl();
          _formData['Workshop'] = detail.workshop.isNotEmpty
              ? detail.workshop
              : 'HO-';
          _formData['Harga'] = detail.harga;
          _formData['HargaRiil'] = detail.hargaRiil;
          _formData['NomorPO'] = detail.nomorPo;
          _formData['TglPO'] = detail.tglPo;
          _formData['DatelinePO'] = detail.datelinePo;
          _formData['AccCustomer'] = detail.isAccCustomer ? 'Y' : 'N';
          _formData['AccTanggal'] = detail.accTanggal;
          _formData['Memo'] = detail.mapNomor;
          _formData['NomorMemo'] = detail.nomorMemo;
          _formData['Repeat'] = detail.repeatNomor;
          _formData['NoPenawaran'] = detail.penNomor;
          _formData['PenawaranId'] = h['spk_pen_id'] ?? h['so_pen_id'] ?? '';
          _formData['Keterangan'] = detail.keterangan;
          _formData['StatusEdit'] = detail.statusEdit;
          _formData['IsInvoiced'] = detail.isInvoiced ? 1 : 0;
          _formData['HasApprovedInvoice'] = detail.hasApprovedInvoice;
          _formData['isTutupBuku'] = detail.isTutupBuku;
          _formData['HasSpkPpic'] = detail.hasSpkPpic ? 1 : 0;
          _formData['SpkPpic'] = detail.spkPpic;
          _formData['SpkPpicClose'] = h['SpkPpicClose'] ?? 0;
          _formData['HasApprovedUbah'] = detail.hasApprovedUbah;
          _formData['nopo_acc'] = detail.nopoAcc;
          _formData['KepentinganAcc'] = detail.kepentinganAcc;
          _formData['Aktif'] = detail.aktif;
          _formData['Desain'] = detail.desain;
          _formData['NewDesign'] = detail.newDesign ? 'Y' : 'N';
          _formData['InvDc'] = detail.invDc;
          _formData['JmlInvDc'] = detail.jmlInvDc;
          _formData['MapAccCustomer'] = detail.mapAccCustomer;
          _formData['MapAccTanggal'] = detail.mapAccTanggal;

          final initSizes = await repo.getInitSizes();
          if (initSizes.isNotEmpty) {
            final mapExisting = <String, SalesOrderSizeItem>{};
            for (final s in detail.sizes) {
              mapExisting[s.size.trim().toUpperCase()] = s;
            }
            for (final base in initSizes) {
              final existing = mapExisting.remove(
                base.size.trim().toUpperCase(),
              );
              if (existing != null) {
                base.qty = existing.qty;
                base.ld = existing.ld;
                base.pb = existing.pb;
                base.plPendek = existing.plPendek;
                base.plPanjang = existing.plPanjang;
                base.pBahu = existing.pBahu;
                base.lLengan = existing.lLengan;
                base.lManset = existing.lManset;
                base.lPinggang = existing.lPinggang;
                base.pCelana = existing.pCelana;
                base.lPanggul = existing.lPanggul;
                base.lPaha = existing.lPaha;
                base.pesak = existing.pesak;
                base.lLutut = existing.lLutut;
                base.lBawah = existing.lBawah;
              }
            }
            _sizes = SalesOrderSizeItem.deduplicate([
              ...initSizes,
              ...mapExisting.values,
            ]);
          } else {
            _sizes = detail.sizes;
          }
          _komponen = detail.komponen.isNotEmpty
              ? detail.komponen
              : await repo.getKomponenMaster();
          _alokasi = detail.alokasi;
          _wasApprovedOnLoad = detail.isAccCustomer;
        }
      } else {
        // Init grids for create mode
        final initSizes = await repo.getInitSizes();
        final initKomponen = await repo.getKomponenMaster();
        _sizes = initSizes;
        _komponen = initKomponen;
      }

      await _loadJenisOrderAndSpecs(_formData['Divisi']?.toString() ?? '1');
      if ((_isDivisi3 || _isDivisi4) &&
          !_isJoBebasUkuran &&
          _formData['StandarUkuran'] == 'KENCANA' &&
          (_formData['JoKode']?.toString().isNotEmpty ?? false)) {
        await _applyStandarUkuranSilently();
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Gagal memuat data awal SO: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  static const List<String> _joNonBahanOtomatis = [
    'BR',
    'DP',
    'KS',
    'PL',
    'SB',
    'SD',
    'TG',
    'PM',
  ];

  String get _divisiChar {
    final raw = _formData['Divisi']?.toString() ?? '1';
    return raw.isNotEmpty ? raw.substring(0, 1) : '1';
  }

  bool get _isDivisi3 => _divisiChar == '3';
  bool get _isDivisi4 => _divisiChar == '4';
  bool get _isDivisiSpanduk => _divisiChar == '1';

  String get _kategoriUkuran {
    final jo = _formData['JoKode']?.toString().toUpperCase().trim() ?? '';
    if (jo == 'CL') return 'BAWAHAN';
    if (jo == 'WP') return 'WEARPACK';
    return 'ATASAN';
  }

  bool get _isJoBebasUkuran {
    final jo = _formData['JoKode']?.toString().toUpperCase().trim() ?? '';
    final jenis = _formData['JenisOrder']?.toString().toUpperCase() ?? '';
    return jo == 'CM' ||
        (jo == 'LL' && !_isDivisi3) ||
        jenis.contains('CELEMEK');
  }

  void _kosongkanSpanduk() {
    if (!_isDivisiSpanduk) return;
    _formData['Gramasi'] = '';
    _formData['Sablon'] = 'N';
    _formData['Bordir'] = 'N';
    _formData['Sublim'] = 'N';
    _formData['Ukuran'] = '';
    _formData['WarnaBadan'] = '';
    _formData['WarnaLengan'] = '';
    _formData['WarnaLain'] = '';
  }

  void _sanitizeSizes() {
    if (_isJoBebasUkuran) return;
    final kat = _kategoriUkuran;
    for (final r in _sizes) {
      if (kat == 'BAWAHAN') {
        r.ld = 0;
        r.pb = 0;
        r.plPendek = 0;
        r.plPanjang = 0;
        r.pBahu = 0;
        r.lLengan = 0;
        r.lManset = 0;
      } else if (kat == 'ATASAN') {
        r.lPinggang = 0;
        r.pCelana = 0;
        r.lPanggul = 0;
        r.lPaha = 0;
        r.pesak = 0;
        r.lLutut = 0;
        r.lBawah = 0;
      }
    }
  }

  Future<void> _loadJenisOrderAndSpecs(String divisi) async {
    final repo = ref.read(salesOrderRepositoryProvider);
    final joRes = await repo.getJenisOrderList(divisi);
    final dChar = divisi.isNotEmpty ? divisi.substring(0, 1) : '1';
    final spkRes = (dChar == '1' || dChar == '5')
        ? await repo.getSpkInformasi(dChar)
        : const MapSpkInformasi();

    if (mounted) {
      setState(() {
        _joList = joRes;
        _spkInfo = spkRes;
      });
    }
  }

  void _onFieldChange(String key, dynamic value) {
    setState(() {
      _formData[key] = value;

      if (key == 'Divisi') {
        final dStr = value.toString();
        final dChar = dStr.isNotEmpty ? dStr.substring(0, 1) : '1';
        _loadJenisOrderAndSpecs(dStr);
        _formData['JoKode'] = '';
        _formData['JenisOrder'] = '';

        if (dChar == '3') {
          const kaosanVarians = ['KAOSAN', 'ANAK', 'TUNIK', 'POLO'];
          if (!kaosanVarians.contains(_formData['VarianUkuran'])) {
            _formData['VarianUkuran'] = 'KAOSAN';
          }
          _formData['BahanPakai'] = 'Y';
        } else if (dChar == '4') {
          const atasanVarians = [
            'LENGAN_PENDEK',
            'LENGAN_PANJANG',
            'RAGLAN_LP',
            'KEMEJA_WANITA',
            'KEMEJA_PRIA',
          ];
          if (!atasanVarians.contains(_formData['VarianUkuran'])) {
            _formData['VarianUkuran'] = 'LENGAN_PENDEK';
          }
        }

        if (dChar == '1') {
          _kosongkanSpanduk();
        }
        _formVersion++;
      } else if (key == 'JoKode') {
        final jo = value.toString().toUpperCase().trim();
        if (_isDivisi3) {
          _formData['BahanPakai'] = _joNonBahanOtomatis.contains(jo)
              ? 'N'
              : 'Y';
        } else {
          if (_kategoriUkuran == 'BAWAHAN') {
            _formData['VarianUkuran'] = 'STANDAR';
          } else {
            const atasanVarians = [
              'LENGAN_PENDEK',
              'LENGAN_PANJANG',
              'RAGLAN_LP',
              'KEMEJA_WANITA',
              'KEMEJA_PRIA',
            ];
            if (!atasanVarians.contains(_formData['VarianUkuran'])) {
              _formData['VarianUkuran'] = 'LENGAN_PENDEK';
            }
          }
        }
        _formVersion++;
      } else if (key == 'StandarUkuran') {
        if (value == 'KLIEN') {
          for (final s in _sizes) {
            s.adaStandar = false;
          }
        }
      } else if (key == 'Memo' && (value?.toString().trim().isEmpty ?? true)) {
        _isMapLocked = false;
        _formData['MapAccCustomer'] = 'N';
        _formData['MapAccTanggal'] = '';
        if (_isSjMemoLocked) {
          _isSjMemoLocked = false;
          _formData['NomorMemo'] = '';
        }
      } else if (key == 'NomorMemo' &&
          (value?.toString().trim().isEmpty ?? true)) {
        _isSjMemoLocked = false;
        if (_isMapLocked) {
          _isMapLocked = false;
          _formData['Memo'] = '';
          _formData['MapAccCustomer'] = 'N';
          _formData['MapAccTanggal'] = '';
        }
      }
    });

    if (key == 'JoKode' || key == 'StandarUkuran' || key == 'VarianUkuran') {
      if ((_isDivisi3 || _isDivisi4) &&
          !_isJoBebasUkuran &&
          _formData['StandarUkuran'] == 'KENCANA' &&
          (_formData['JoKode']?.toString().isNotEmpty ?? false)) {
        _applyStandarUkuranSilently();
      }
    }
  }

  // --- ACTIONS & PICKERS ---
  void _applySalesFromCurrentUser() {
    final user = ref.read(authProvider).user;
    final isManager = user?.isManager ?? false;
    _isSalesLocked = !isManager;

    // Auto-fill salesman dari user login (untuk SO create).
    // Non-manager tidak bisa mengubah field salesman.
    if (!isManager) {
      final salesKode = user?.salesKode?.trim() ?? '';
      final salesNama = user?.salesNama?.trim() ?? '';
      if (_isEditMode) {
        // Edit mode: pertahankan salesman dari data SO, tetapi tidak boleh diubah.
        if ((salesKode.isNotEmpty || salesNama.isNotEmpty) &&
            (_formData['SalesKode']?.toString().isEmpty ?? true)) {
          _formData['SalesKode'] = salesKode;
          _formData['SalesNama'] = salesNama;
        }
      } else {
        // Create mode: auto-fill dari user login.
        _formData['SalesKode'] = salesKode;
        _formData['SalesNama'] = salesNama;
      }
    }
  }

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

  Future<void> _pilihSjMemo() async {
    if (_isSjMemoLocked) return;
    final item = await showSjMemoPickerModal(context);
    if (item == null || !mounted) return;

    final noSj = item['Nomor']?.toString().trim() ?? '';
    if (noSj.isEmpty) return;

    setState(() {
      _formData['NomorMemo'] = noSj;
      _formVersion++;
    });

    final lookupRepo = ref.read(lookupRepositoryProvider);
    final list = await lookupRepo.getSjMemoMapList(noSj);
    if (!mounted) return;

    if (list.isEmpty) {
      AppToast.warning(context, 'SJ Memo tersebut tidak memiliki detail MAP.');
      setState(() {
        _formData['NomorMemo'] = '';
        _formVersion++;
      });
      return;
    }

    String? chosenMap;
    if (list.length == 1) {
      chosenMap = list.first['kode']?.toString().trim();
    } else {
      chosenMap = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih MAP dari SJ Memo $noSj',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, idx) {
                      final m = list[idx];
                      final kode = m['kode']?.toString() ?? '';
                      final nama = m['nama']?.toString() ?? '-';
                      final jml = m['jumlah'] ?? 0;
                      return ListTile(
                        title: Text(
                          kode,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          '$nama (Jml: $jml)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pop(ctx, kode),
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

    if (chosenMap == null || chosenMap.isEmpty || !mounted) return;
    final loaded = await _loadMapDataByNomor(chosenMap);
    if (!mounted) return;
    if (!loaded) {
      setState(() {
        _formData['Memo'] = '';
        _formData['NomorMemo'] = '';
        _isMapLocked = false;
        _formVersion++;
      });
      return;
    }
    setState(() {
      _isMapLocked = true;
      _isSjMemoLocked = false;
    });
  }

  Future<void> _pilihMemoMap() async {
    if (_isMapLocked) return;
    // Selaras Manksi: daftar tidak disaring oleh isian form.
    final item = await showMapPickerModal(context, title: 'Pilih No. MAP');
    if (item == null || !mounted) return;

    final no = item['Nomor']?.toString().trim() ?? '';
    if (no.isEmpty) return;

    final loaded = await _loadMapDataByNomor(no, fallbackItem: item);
    if (!mounted || !loaded) return;

    final lookupRepo = ref.read(lookupRepositoryProvider);
    final sjList = await lookupRepo.findSjMemoByMap(no);
    if (!mounted) return;
    setState(() {
      _isMapLocked = false;
      if (sjList.length == 1) {
        _formData['NomorMemo'] = sjList.first;
        _isSjMemoLocked = true;
      } else {
        _isSjMemoLocked = false;
      }
      _formVersion++;
    });
  }

  Future<bool> _loadMapDataByNomor(
    String no, {
    Map<String, dynamic>? fallbackItem,
  }) async {
    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.getMemoDetail(no);
    if (!mounted) return false;

    if (res != null && res['header'] != null) {
      final h = res['header'] as Map<String, dynamic>;
      final divisiMap = (h['mspk_divisi'] ?? '').toString();
      final bastNew = (h['mspk_bastnew'] as num?)?.toInt() ?? 0;
      // Divisi 4 (Garmen): MAP hanya boleh dipakai jika Cetak BAST sudah
      // dibuat (mspk_bastnew = 1). Backend juga memvalidasi ini saat simpan.
      if (divisiMap.startsWith('4') && bastNew != 1) {
        AppToast.error(
          context,
          'MAP ini belum dibuatkan Cetak BAST. Silakan buat BAST MAP terlebih dahulu sebelum bisa dipakai di SO.',
        );
        return false;
      }

      final sRaw = res['sizes'] as List? ?? [];
      setState(() {
        _formData['Memo'] = no;
        _formData['Nama'] =
            h['mspk_nama'] ?? fallbackItem?['Nama'] ?? _formData['Nama'];
        _formData['Nama2'] =
            h['mspk_nama2'] ?? h['mspk_nama'] ?? _formData['Nama2'];
        _formData['CustKode'] = h['mspk_cus_kode'] ?? _formData['CustKode'];
        _formData['CustNama'] = h['cus_nama'] ?? _formData['CustNama'];
        _formData['PerushKode'] =
            h['mspk_perush_kode'] ?? _formData['PerushKode'];
        _formData['NamaPerusahaan'] =
            h['perush_nama'] ?? _formData['NamaPerusahaan'];
        _formData['SalesKode'] = h['mspk_sal_kode'] ?? _formData['SalesKode'];
        _formData['SalesNama'] = h['sal_nama'] ?? _formData['SalesNama'];
        _formData['JoKode'] = h['mspk_jo_kode'] ?? _formData['JoKode'];
        _formData['JenisOrder'] = h['jo_nama'] ?? _formData['JenisOrder'];
        _formData['Divisi'] = (h['mspk_divisi'] ?? _formData['Divisi'])
            .toString();
        _formData['Tipe'] = h['mspk_tipe'] ?? _formData['Tipe'];
        final cab2 = h['mspk_cab2']?.toString().trim() ?? '';
        if (cab2.isNotEmpty) {
          _formData['Cab'] = cab2;
          _formData['Workshop'] =
              h['workshop2']?.toString().trim().isNotEmpty == true
              ? h['workshop2'].toString()
              : cab2;
        } else if ((h['mspk_cab']?.toString().trim().isNotEmpty ?? false)) {
          _formData['Cab'] = h['mspk_cab'].toString();
          _formData['Workshop'] =
              h['workshop']?.toString().trim().isNotEmpty == true
              ? h['workshop'].toString()
              : h['mspk_cab'].toString();
        }
        final rencanaOrder = (h['mspk_rencana_order'] as num?)?.toInt() ?? 0;
        final jml = rencanaOrder > 0
            ? rencanaOrder
            : ((h['mspk_jumlah'] as num?)?.toInt() ??
                  (fallbackItem?['Jumlah'] as num?)?.toInt() ??
                  0);
        if (jml > 0) _formData['Jumlah'] = jml;
        _formData['Panjang'] =
            (h['mspk_panjang'] as num?)?.toDouble() ?? _formData['Panjang'];
        _formData['Lebar'] =
            (h['mspk_lebar'] as num?)?.toDouble() ?? _formData['Lebar'];
        _formData['Ukuran'] =
            h['mspk_ukuran'] ?? fallbackItem?['Ukuran'] ?? _formData['Ukuran'];
        _formData['Kain'] =
            h['mspk_kain'] ?? fallbackItem?['Bahan'] ?? _formData['Kain'];
        _formData['Gramasi'] = h['mspk_gramasi'] ?? _formData['Gramasi'];
        _formData['Finishing'] = h['mspk_finishing'] ?? _formData['Finishing'];
        _formData['Sablon'] = h['mspk_sablon'] ?? _formData['Sablon'];
        _formData['Bordir'] = h['mspk_bordir'] ?? _formData['Bordir'];
        _formData['Sublim'] = h['mspk_sublim'] ?? _formData['Sublim'];
        _formData['Harga'] =
            (h['mspk_harga'] as num?)?.toDouble() ?? _formData['Harga'];
        _formData['HargaRiil'] =
            (h['mspk_hargariil'] as num?)?.toDouble() ?? _formData['HargaRiil'];
        _formData['NoPenawaran'] =
            h['mspk_pen_nomor'] ?? _formData['NoPenawaran'];
        _formData['PenawaranId'] = h['mspk_pen_id'] ?? _formData['PenawaranId'];
        _formData['NomorPO'] = h['mspk_nomor_po'] ?? _formData['NomorPO'];
        _formData['TglPO'] = h['mspk_tgl_po'] ?? _formData['TglPO'];
        _formData['AccCustomer'] =
            h['mspk_acc_customer'] ?? _formData['AccCustomer'];
        _formData['AccTanggal'] =
            h['mspk_acc_tanggal'] ?? _formData['AccTanggal'];
        _formData['MapAccCustomer'] = h['mspk_acc_customer'] ?? 'N';
        _formData['MapAccTanggal'] = h['mspk_acc_tanggal'] ?? '';

        // Sync sizes if any
        if (sRaw.isNotEmpty) {
          for (final s in sRaw) {
            final sizeName = s['mspks_size']?.toString().toUpperCase();
            final qty = (s['mspks_qty'] as num?)?.toInt() ?? 0;
            final idx = _sizes.indexWhere(
              (el) => el.size.toUpperCase() == sizeName,
            );
            if (idx != -1) {
              _sizes[idx].qty = qty;
            }
          }
        }
        _kosongkanSpanduk();
        _formVersion++;
      });
      await _loadJenisOrderAndSpecs(_formData['Divisi']);
      if ((_isDivisi3 || _isDivisi4) &&
          !_isJoBebasUkuran &&
          _formData['StandarUkuran'] == 'KENCANA' &&
          (_formData['JoKode']?.toString().isNotEmpty ?? false)) {
        await _applyStandarUkuranSilently();
      }
      if (mounted) AppToast.success(context, 'Data MAP $no berhasil ditarik.');
      return true;
    } else if (fallbackItem != null) {
      setState(() {
        _formData['Memo'] = no;
        _formData['Nama'] = fallbackItem['Nama'] ?? _formData['Nama'];
        final jml = (fallbackItem['Jumlah'] as num?)?.toInt() ?? 0;
        if (jml > 0) _formData['Jumlah'] = jml;
        if (fallbackItem['Ukuran'] != null) {
          _formData['Ukuran'] = fallbackItem['Ukuran'];
        }
        if (fallbackItem['Bahan'] != null) {
          _formData['Kain'] = fallbackItem['Bahan'];
        }
        _formVersion++;
      });
      AppToast.warning(
        context,
        'Detail lengkap MAP tidak tersedia, data ringkas diisi.',
      );
      return true;
    }
    return false;
  }

  Future<void> _pilihRepeatSo() async {
    final item = await showSpkPickerModal(
      context,
      filterMode: 'so',
      title: 'Repeat dari Sales Order Lama',
    );
    if (item == null || !mounted) return;

    final no = item['Nomor']?.toString().trim() ?? '';
    if (no.isEmpty) return;

    final map = _formData['Memo']?.toString().trim() ?? '';
    if (map.isNotEmpty) {
      final lanjut = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Timpa data dari MAP?'),
          content: Text(
            'No. MAP $map sudah terisi. Repeat SO $no akan menimpa data dari '
            'MAP (termasuk customer), sedangkan nomor MAP tetap terpasang.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Timpa'),
            ),
          ],
        ),
      );
      if (lanjut != true || !mounted) return;
    }

    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.getRepeatDetail(no);
    if (!mounted) return;

    if (res != null && res['header'] != null) {
      final h = res['header'] as Map<String, dynamic>;
      setState(() {
        _formData['Repeat'] = no;
        _formData['Nama'] =
            h['spk_nama'] ?? h['so_nama'] ?? item['Nama'] ?? _formData['Nama'];
        _formData['Nama2'] =
            h['spk_nama2'] ?? h['so_nama2'] ?? _formData['Nama2'];
        _formData['CustKode'] =
            h['spk_cus_kode'] ?? h['so_cus_kode'] ?? _formData['CustKode'];
        _formData['CustNama'] =
            h['Customer'] ?? h['cus_nama'] ?? _formData['CustNama'];
        _formData['PerushKode'] =
            h['spk_perush_kode'] ??
            h['so_perush_kode'] ??
            _formData['PerushKode'];
        _formData['NamaPerusahaan'] =
            h['NamaPerusahaan'] ??
            h['perush_nama'] ??
            _formData['NamaPerusahaan'];
        _formData['SalesKode'] =
            h['spk_sal_kode'] ?? h['so_sal_kode'] ?? _formData['SalesKode'];
        _formData['SalesNama'] =
            h['Sales'] ?? h['sal_nama'] ?? _formData['SalesNama'];
        _formData['JoKode'] =
            h['spk_jo_kode'] ?? h['so_jo_kode'] ?? _formData['JoKode'];
        _formData['JenisOrder'] =
            h['JenisOrder'] ?? h['jo_nama'] ?? _formData['JenisOrder'];
        _formData['Divisi'] =
            (h['spk_divisi'] ??
                    h['so_divisi'] ??
                    item['Divisi'] ??
                    _formData['Divisi'])
                .toString();
        _formData['Tipe'] = h['spk_tipe'] ?? h['so_tipe'] ?? _formData['Tipe'];
        // Sengaja dinolkan saat Repeat SO — user isi ulang qty pesanan baru
        _formData['Jumlah'] = 0;
        _formData['Panjang'] =
            (h['spk_panjang'] ?? h['so_panjang'] as num?)?.toDouble() ??
            _formData['Panjang'];
        _formData['Lebar'] =
            (h['spk_lebar'] ?? h['so_lebar'] as num?)?.toDouble() ??
            _formData['Lebar'];
        _formData['Ukuran'] =
            h['spk_ukuran'] ??
            h['so_ukuran'] ??
            item['Ukuran'] ??
            _formData['Ukuran'];
        _formData['Kain'] =
            h['spk_kain'] ?? h['so_kain'] ?? item['Kain'] ?? _formData['Kain'];
        _formData['Gramasi'] =
            h['spk_gramasi'] ?? h['so_gramasi'] ?? _formData['Gramasi'];
        _formData['Finishing'] =
            h['spk_finishing'] ??
            h['so_finishing'] ??
            item['Finishing'] ??
            _formData['Finishing'];
        _formData['Sablon'] =
            h['spk_sablon'] ?? h['so_sablon'] ?? _formData['Sablon'];
        _formData['Bordir'] =
            h['spk_bordir'] ?? h['so_bordir'] ?? _formData['Bordir'];
        _formData['Sublim'] =
            h['spk_sublim'] ?? h['so_sublim'] ?? _formData['Sublim'];
        _formData['BahanPakai'] =
            h['spk_bahan'] ?? h['so_bahan'] ?? _formData['BahanPakai'];
        _formData['StandarUkuran'] =
            h['spk_standar_ukuran'] ??
            h['so_standar_ukuran'] ??
            _formData['StandarUkuran'];
        _formData['VarianUkuran'] =
            h['spk_varian_ukuran'] ??
            h['so_varian_ukuran'] ??
            _formData['VarianUkuran'];
        _formData['WarnaBadan'] =
            h['spk_warna_badan'] ??
            h['so_warna_badan'] ??
            _formData['WarnaBadan'];
        _formData['WarnaLengan'] =
            h['spk_warna_lengan'] ??
            h['so_warna_lengan'] ??
            _formData['WarnaLengan'];
        _formData['WarnaLain'] =
            h['spk_warna_lain'] ?? h['so_warna_lain'] ?? _formData['WarnaLain'];
        _formData['Harga'] =
            (h['spk_harga'] ?? h['so_harga'] as num?)?.toDouble() ??
            _formData['Harga'];
        _formData['HargaRiil'] =
            (h['spk_hargariil'] ?? h['so_hargariil'] as num?)?.toDouble() ??
            _formData['HargaRiil'];

        // Nolkan qty size tapi pertahankan dimensi bila ada dtlSize
        final dtlSize = res['dtlSize'] as List? ?? [];
        for (final s in _sizes) {
          s.qty = 0;
          final found = dtlSize.cast<Map<String, dynamic>?>().firstWhere(
            (r) => r?['size']?.toString().toUpperCase() == s.size.toUpperCase(),
            orElse: () => null,
          );
          if (found != null) {
            final parsed = SalesOrderSizeItem.fromJson(found);
            s.ld = parsed.ld;
            s.pb = parsed.pb;
            s.plPendek = parsed.plPendek;
            s.plPanjang = parsed.plPanjang;
            s.pBahu = parsed.pBahu;
            s.lLengan = parsed.lLengan;
            s.lManset = parsed.lManset;
            s.lPinggang = parsed.lPinggang;
            s.pCelana = parsed.pCelana;
            s.lPanggul = parsed.lPanggul;
            s.lPaha = parsed.lPaha;
            s.pesak = parsed.pesak;
            s.lLutut = parsed.lLutut;
            s.lBawah = parsed.lBawah;
          }
        }
        _kosongkanSpanduk();
        _formVersion++;
      });
      await _loadJenisOrderAndSpecs(_formData['Divisi']);
      if (mounted) {
        AppToast.success(
          context,
          'Data disalin dari SO $no. Qty dikosongkan, silakan isi ulang.',
        );
      }
    } else {
      setState(() {
        _formData['Repeat'] = no;
        _formData['Nama'] = item['Nama'] ?? _formData['Nama'];
        _formData['Jumlah'] = 0;
        for (final s in _sizes) {
          s.qty = 0;
        }
        if (item['Ukuran'] != null) _formData['Ukuran'] = item['Ukuran'];
        if (item['Kain'] != null) _formData['Kain'] = item['Kain'];
        if (item['Finishing'] != null) {
          _formData['Finishing'] = item['Finishing'];
        }
        _formVersion++;
      });
      AppToast.warning(
        context,
        'Detail lengkap SO tidak tersedia, data ringkas diisi.',
      );
    }
  }

  Future<void> _pilihPenawaran() async {
    final item = await showPenawaranPickerModal(
      context,
      custKode: _formData['CustKode']?.toString(),
    );
    if (item == null || !mounted) return;

    final penNomor = item['pen_nomor']?.toString().trim() ?? '';
    if (penNomor.isEmpty) return;

    setState(() {
      _formData['NoPenawaran'] = penNomor;
      _formData['PenawaranId'] = item['id']?.toString() ?? '';
      if ((_formData['CustKode']?.toString().isEmpty ?? true) &&
          item['pen_cus_kode'] != null) {
        _formData['CustKode'] = item['pen_cus_kode'].toString();
        _formData['CustNama'] = item['cus_nama']?.toString() ?? '';
      }
      if (item['Nama'] != null && item['Nama'].toString().isNotEmpty) {
        _formData['Nama'] = item['Nama'];
      }
      if (item['Bahan'] != null && item['Bahan'].toString().isNotEmpty) {
        _formData['Kain'] = item['Bahan'];
      }
      if (item['Ukuran'] != null && item['Ukuran'].toString().isNotEmpty) {
        _formData['Ukuran'] = item['Ukuran'];
      }
      final qty = (item['Qty'] as num?)?.toInt() ?? 0;
      if (qty > 0) {
        _formData['Jumlah'] = qty;
      }
      final harga = (item['Harga'] as num?)?.toDouble() ?? 0.0;
      if (harga > 0) {
        _formData['Harga'] = harga;
      }
      _formVersion++;
    });
    AppToast.success(context, 'Penawaran $penNomor berhasil dikaitkan.');
  }

  Future<void> _pilihInvDc() async {
    if (_isDivisi3) {
      final item = await showSoKaosanPickerModal(
        context,
        joKode: _formData['JoKode']?.toString(),
      );
      if (item == null || !mounted) return;
      final no = item['Nomor']?.toString().trim() ?? '';
      if (no.isEmpty) return;
      setState(() {
        _formData['InvDc'] = no;
        _formData['JmlInvDc'] = 0;
        _formVersion++;
      });
      return;
    }

    final item = await showInvDcPickerModal(context);
    if (item == null || !mounted) return;
    final no = item['Nomor']?.toString().trim() ?? '';
    if (no.isEmpty) return;

    setState(() {
      _formData['InvDc'] = no;
      _formData['JmlInvDc'] = (item['Qty'] as num?)?.toInt() ?? 0;
      _formVersion++;
    });
    await _validateInvDc(no);
  }

  Future<void> _validateInvDc(String nomor) async {
    final trimmed = nomor.trim();
    if (trimmed.isEmpty || _isDivisi3) {
      if (mounted) {
        setState(() => _formData['JmlInvDc'] = 0);
      }
      return;
    }
    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.validateField(
      'invdc',
      trimmed,
      _formData['Nomor']?.toString() ?? '',
    );
    if (!mounted) return;
    if (res['valid'] == true) {
      final data = res['data'];
      final jml = (data is Map ? (data['jumlah'] as num?)?.toInt() : null) ?? 0;
      setState(() {
        _formData['InvDc'] = trimmed;
        _formData['JmlInvDc'] = jml;
      });
    } else {
      setState(() => _formData['JmlInvDc'] = 0);
      AppToast.error(
        context,
        res['message']?.toString() ?? 'No. Invoice DC tidak valid.',
      );
    }
  }

  Future<void> _pilihHistoryAlokasi() async {
    final custKode = _formData['CustKode']?.toString().trim() ?? '';
    if (custKode.isEmpty) {
      AppToast.warning(
        context,
        'Pilih Customer terlebih dahulu untuk melihat riwayat alamat.',
      );
      return;
    }
    final selected = await showHistoryAlokasiPickerModal(
      context,
      cusKode: custKode,
    );
    if (selected == null || !mounted) return;

    setState(() {
      _alokasi.add(
        SalesOrderAlokasiItem(
          urut: _alokasi.length + 1,
          toko: selected['Toko']?.toString().trim() ?? '',
          alamat: selected['Alamat']?.toString().trim() ?? '',
          kota: selected['Kota']?.toString().trim() ?? '',
        ),
      );
      _formVersion++;
    });
  }

  Future<bool> _applyStandarUkuranSilently() async {
    final joKode = _formData['JoKode']?.toString() ?? '';
    if (joKode.isEmpty) return false;
    final varian =
        _formData['VarianUkuran']?.toString().trim().isNotEmpty == true
        ? _formData['VarianUkuran'].toString()
        : (_kategoriUkuran == 'BAWAHAN' ? 'STANDAR' : 'LENGAN_PENDEK');
    final repo = ref.read(salesOrderRepositoryProvider);
    final res = await repo.getStandarUkuran(joKode, varian);
    if (!mounted) return false;
    if (res.isEmpty) {
      setState(() {
        for (final s in _sizes) {
          s.adaStandar = false;
        }
      });
      return false;
    }

    setState(() {
      final mapRes = {
        for (final item in res) item.size.trim().toUpperCase(): item,
      };
      for (final s in _sizes) {
        final item = mapRes[s.size.trim().toUpperCase()];
        if (item != null) {
          s.ld = item.ld;
          s.pb = item.pb;
          s.plPendek = item.plPendek;
          s.plPanjang = item.plPanjang;
          s.pBahu = item.pBahu;
          s.lLengan = item.lLengan;
          s.lManset = item.lManset;
          s.lPinggang = item.lPinggang;
          s.pCelana = item.pCelana;
          s.lPanggul = item.lPanggul;
          s.lPaha = item.lPaha;
          s.pesak = item.pesak;
          s.lLutut = item.lLutut;
          s.lBawah = item.lBawah;
          s.adaStandar = true;
        } else {
          s.adaStandar = false;
        }
      }
      _formVersion++;
    });
    return true;
  }

  Future<void> _loadStandarUkuran() async {
    final joKode = _formData['JoKode']?.toString() ?? '';
    if (joKode.isEmpty) {
      AppToast.warning(context, 'Pilih Jenis Order terlebih dahulu.');
      return;
    }
    final applied = await _applyStandarUkuranSilently();
    if (!mounted) return;
    if (applied) {
      AppToast.success(context, 'Standar ukuran berhasil diterapkan.');
    } else {
      AppToast.info(
        context,
        'Tidak ada tabel standar ukuran untuk jenis order ini.',
      );
    }
  }

  void _syncSizesToKetUkuran() {
    final parts = _sizes
        .where((s) => s.qty > 0)
        .map((s) => '${s.size}: ${s.qty}')
        .toList();
    if (parts.isNotEmpty) {
      setState(() {
        _formData['Ukuran'] = parts.join(', ');
        _formVersion++;
      });
      AppToast.success(context, 'Keterangan ukuran berhasil diperbarui.');
    } else {
      AppToast.warning(context, 'Belum ada Qty size yang diisi.');
    }
  }

  // --- VALIDATION AND SAVE ---
  Future<void> _validateAndSave() async {
    setState(() => _showValidationErrors = true);

    // 1. Validasi Wajib Header
    for (final key in ['Tanggal', 'Dateline']) {
      if (_formData[key]?.toString().trim().isEmpty ?? true) {
        AppToast.error(context, '$key harus diisi.');
        _tabController.animateTo(0);
        return;
      }
    }
    if (_formData['PerushKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Perusahaan harus diisi.');
      _tabController.animateTo(0);
      return;
    }
    if (_formData['CustKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Customer harus diisi.');
      _tabController.animateTo(0);
      return;
    }
    if (_formData['SalesKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Sales harus diisi.');
      _tabController.animateTo(0);
      return;
    }
    if (_formData['JoKode']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Jenis Order harus diisi.');
      _tabController.animateTo(0);
      return;
    }
    if (_formData['Nama']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Nama Sales Order harus diisi.');
      _tabController.animateTo(0);
      return;
    }
    if (_formData['Cab']?.toString().trim().isEmpty ?? true) {
      AppToast.error(context, 'Workshop (Cabang) harus diisi.');
      _tabController.animateTo(0);
      return;
    }

    final divisiStr = (_formData['Divisi']?.toString() ?? '1').substring(0, 1);
    final isDivisi3 = divisiStr == '3';
    final isDivisi4 = divisiStr == '4';
    final qtyOrder = (_formData['Jumlah'] as num?)?.toInt() ?? 0;

    if (isDivisi4 && (_formData['Tipe']?.toString().trim().isEmpty ?? true)) {
      AppToast.error(context, 'Tipe SO wajib dipilih untuk Divisi Garmen.');
      _tabController.animateTo(0);
      return;
    }

    // Ketentuan MAP (selaras Manksi):
    // - Wajib hanya untuk Jenis Order BU/WP/JS/JK; boleh MAP atau SJ Memo.
    // - Divisi 4 (Garmen): MAP wajib dan harus sudah Cetak BAST
    //   (dicek saat MAP dipilih di _loadMapDataByNomor & di backend saat save).
    // - Divisi 1 (Spanduk) & 5 (MMT): No. MAP tidak wajib.
    final joKode = _formData['JoKode']?.toString().toUpperCase() ?? '';
    const joWajibMap = ['BU', 'WP', 'JS', 'JK'];
    final hasMemo = _formData['Memo']?.toString().trim().isNotEmpty ?? false;
    final hasNomorMemo =
        _formData['NomorMemo']?.toString().trim().isNotEmpty ?? false;
    if (joWajibMap.contains(joKode) && !hasMemo && !hasNomorMemo) {
      AppToast.error(
        context,
        'No. MAP atau SJ Memo wajib diisi untuk Jenis Order $joKode.',
      );
      _tabController.animateTo(0);
      return;
    }

    if (qtyOrder <= 0) {
      AppToast.error(context, 'Jumlah pesanan harus lebih besar dari 0.');
      _tabController.animateTo(0);
      return;
    }

    // 2. Dimensi MMT / Spanduk
    // Divisi 1 (Spanduk) & 5 (MMT) tidak memakai detail size; acuan qty
    // adalah luas (Panjang x Lebar), jadi keduanya wajib > 0.
    if (divisiStr == '1' || divisiStr == '5') {
      final p = (_formData['Panjang'] as num?)?.toDouble() ?? 0.0;
      final l = (_formData['Lebar'] as num?)?.toDouble() ?? 0.0;
      if (p <= 0 || l <= 0) {
        AppToast.error(
          context,
          'Panjang dan Lebar harus diisi untuk divisi MMT/Spanduk.',
        );
        _tabController.animateTo(0);
        return;
      }
    }

    // 3. Garmen Detail Size Check
    const nonSizeJo = ['BR', 'SB', 'SD', 'PL', 'DP', 'TG', 'PM', 'LL', 'CM'];
    final jenisOrderUpper =
        _formData['JenisOrder']?.toString().toUpperCase() ?? '';
    if (isDivisi4 &&
        !nonSizeJo.contains(joKode) &&
        !jenisOrderUpper.contains('CELEMEK')) {
      final totalSize = _sizes.fold(0, (sum, s) => sum + s.qty);
      if (totalSize == 0) {
        AppToast.error(
          context,
          'Divisi Garmen: Qty Order di Detail Size harus diisi.',
        );
        _tabController.animateTo(1);
        return;
      }
      if (totalSize != qtyOrder) {
        AppToast.error(
          context,
          'Jumlah SO ($qtyOrder) vs Total Qty Size ($totalSize) harus sama.',
        );
        _tabController.animateTo(1);
        return;
      }
    }

    // 6. Alokasi Qty Check
    if (_alokasi.isNotEmpty) {
      final sumAlokasi = _alokasi.fold(0, (sum, a) => sum + a.jumlah);
      if (sumAlokasi > 0 && sumAlokasi != qtyOrder) {
        AppToast.error(
          context,
          'Jumlah SO ($qtyOrder) vs Total Alokasi ($sumAlokasi) berbeda.',
        );
        _tabController.animateTo(3);
        return;
      }
    }

    // 7. Persetujuan Customer (ACC) jika tanpa MAP (bypass Divisi 3)
    if (!hasMemo && !isDivisi3) {
      if (_formData['AccCustomer'] != 'Y') {
        AppToast.error(
          context,
          'Customer belum menyetujui pesanan ini. SO tidak bisa disimpan tanpa ACC.',
        );
        _tabController.animateTo(1);
        return;
      }
      if (_formData['AccTanggal']?.toString().trim().isEmpty ?? true) {
        AppToast.error(context, 'Tanggal persetujuan customer wajib diisi.');
        _tabController.animateTo(1);
        return;
      }
      if (!_isEditMode || !_wasApprovedOnLoad) {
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

    // 8. Validasi Dateline PO >= Tgl PO
    final tglPoStr = _formData['TglPO']?.toString().trim() ?? '';
    final datelinePoStr = _formData['DatelinePO']?.toString().trim() ?? '';
    if (tglPoStr.length >= 10 && datelinePoStr.length >= 10) {
      final tglPo = DateTime.tryParse(tglPoStr.substring(0, 10));
      final datelinePo = DateTime.tryParse(datelinePoStr.substring(0, 10));
      if (tglPo != null && datelinePo != null && datelinePo.isBefore(tglPo)) {
        AppToast.error(context, 'Tanggal Dateline PO harus >= Tanggal PO.');
        _tabController.animateTo(0);
        return;
      }
    }

    // 9. Validasi Dateline Range (min/max hari dari tspk_kepentingan, sesuai Manksi)
    if (_formData['KepentinganAcc']?.toString() != 'ACC') {
      final tglSpkStr = _formData['Tanggal']?.toString().trim() ?? '';
      final tglDlStr = _formData['Dateline']?.toString().trim() ?? '';
      final tglSpk = tglSpkStr.length >= 10
          ? DateTime.tryParse(tglSpkStr.substring(0, 10))
          : null;
      final tglDl = tglDlStr.length >= 10
          ? DateTime.tryParse(tglDlStr.substring(0, 10))
          : null;
      if (tglSpk != null && tglDl != null) {
        final repo = ref.read(salesOrderRepositoryProvider);
        final limits = await repo.getDatelineLimits(
          divisi: _formData['Divisi']?.toString() ?? '1',
          joKode: joKode,
          kepentingan: _formData['StatusKerja']?.toString() ?? 'STANDART',
        );
        if (!mounted) return;
        final isKebal = limits['isKebal'] == true;
        final minHari = (limits['minHari'] as num?)?.toInt() ?? 0;
        final maxHari = (limits['maxHari'] as num?)?.toInt() ?? 0;

        if (!isKebal && (minHari > 0 || maxHari > 0)) {
          final dt1 = DateTime(tglSpk.year, tglSpk.month, tglSpk.day + minHari);
          final dt2 = DateTime(tglSpk.year, tglSpk.month, tglSpk.day + maxHari);
          final dlDate = DateTime(tglDl.year, tglDl.month, tglDl.day);
          if (dlDate.isBefore(dt1) || dlDate.isAfter(dt2)) {
            final statusKerja =
                _formData['StatusKerja']?.toString().toUpperCase() ?? '';
            if (divisiStr == '6' &&
                statusKerja == 'TOP URGENT' &&
                dlDate.isBefore(dt1)) {
              _formData['KepentinganAcc'] = 'MINTA ACC';
              _formData['Aktif'] = 'N';
              AppToast.warning(
                context,
                'Dateline < batas minimum. Membutuhkan ACC kepentingan.',
              );
            } else {
              final fmt = DateFormat('dd-MM-yyyy');
              AppToast.error(
                context,
                'Valid Dateline Range: ${fmt.format(dt1)} s/d ${fmt.format(dt2)}',
              );
              _tabController.animateTo(0);
              return;
            }
          }
        }
      }
    }

    await _executeSave();
  }

  Future<void> _executeSave() async {
    setState(() => _isSaving = true);
    final repo = ref.read(salesOrderRepositoryProvider);

    try {
      _kosongkanSpanduk();
      _sanitizeSizes();

      final header = {
        'spk_nomor': _formData['Nomor']?.toString() ?? '',
        'spk_tanggal': _formData['Tanggal'],
        'spk_dateline': _formData['Dateline'],
        'spk_perush_kode': _formData['PerushKode'],
        'spk_cus_kode': _formData['CustKode'],
        'spk_sal_kode': _formData['SalesKode'],
        'spk_jo_kode': _formData['JoKode'],
        'JenisOrder': _formData['JenisOrder'] ?? '',
        'spk_divisi': _formData['Divisi'],
        'spk_tipe': _formData['Tipe'] ?? '',
        'spk_statuskerja': _formData['StatusKerja'] ?? 'STANDART',
        'spk_nama': _formData['Nama'],
        'spk_nama2': _formData['Nama2'] ?? '',
        'spk_jumlah': _formData['Jumlah'] ?? 1,
        'spk_ukuran': _formData['Ukuran'] ?? '',
        'spk_panjang': _formData['Panjang'] ?? 0.0,
        'spk_lebar': _formData['Lebar'] ?? 0.0,
        'spk_kain': _formData['Kain'] ?? '',
        'spk_gramasi': _formData['Gramasi'] ?? '',
        'spk_finishing': _formData['Finishing'] ?? '',
        'spk_sablon': _formData['Sablon'] ?? 'N',
        'spk_bordir': _formData['Bordir'] ?? 'N',
        'spk_sublim': _formData['Sublim'] ?? 'N',
        'spk_bahan': _formData['BahanPakai'] ?? 'Y',
        'spk_standar_ukuran': _formData['StandarUkuran'] ?? 'KENCANA',
        'spk_varian_ukuran': _formData['VarianUkuran'] ?? 'LENGAN_PENDEK',
        'spk_warna_badan': _formData['WarnaBadan'] ?? '',
        'spk_warna_lengan': _formData['WarnaLengan'] ?? '',
        'spk_warna_lain': _formData['WarnaLain'] ?? '',
        'spk_cab': _formData['Cab'] ?? 'HO-',
        'spk_workshop': _formData['Workshop']?.toString().isNotEmpty == true
            ? _formData['Workshop']
            : (_formData['Cab'] ?? 'HO-'),
        'spk_harga': _formData['Harga'] ?? 0.0,
        'spk_hargariil': _formData['HargaRiil'] ?? 0.0,
        'spk_nomor_po': _formData['NomorPO'] ?? '',
        'spk_tgl_po': _formData['TglPO']?.toString().isNotEmpty == true
            ? _formData['TglPO']
            : null,
        'spk_datelinepo': _formData['DatelinePO']?.toString().isNotEmpty == true
            ? _formData['DatelinePO']
            : null,
        'spk_acc_customer': _formData['AccCustomer'] ?? 'N',
        'spk_acc_tanggal':
            _formData['AccTanggal']?.toString().isNotEmpty == true
            ? _formData['AccTanggal']
            : null,
        'spk_memo': _formData['Memo'] ?? '',
        'spk_nomormemo': _formData['NomorMemo'] ?? '',
        'spk_repeat': _formData['Repeat'] ?? '',
        'spk_pen_nomor': _formData['NoPenawaran'] ?? '',
        'spk_pen_id': _formData['PenawaranId'] ?? '',
        'spk_keterangan': _formData['Keterangan'] ?? '',
        'spk_newdesign': _formData['NewDesign'] ?? 'N',
        'spk_invdc': _formData['InvDc'] ?? '',
        'kepentingan_acc': _formData['KepentinganAcc'] ?? '',
        'spk_aktif': _formData['Aktif'] ?? 'Y',
      };

      final payload = {
        'header': header,
        'dtlSize': _sizes
            .where((s) => s.qty > 0)
            .map((s) => s.toJson())
            .toList(),
        'dtlKetKomponen': _komponen.map((k) => k.toJson()).toList(),
        'alokasi': _alokasi.map((a) => a.toJson()).toList(),
        'isEdit': _isEditMode,
      };

      final res = await repo.save(payload);
      if (!res.success) {
        throw Exception(res.message);
      }

      final savedNomor = res.nomor ?? _formData['Nomor']?.toString() ?? '';
      final rawCab = _formData['Cab']?.toString().trim() ?? '';
      final cab = rawCab.isNotEmpty ? rawCab : 'HO-';

      // Upload file attachments
      String? mainUploadError;
      String? accUploadError;

      if (_mainImageBytes != null) {
        final up = await repo.uploadAttachment(
          bytes: _mainImageBytes!,
          filename: _mainImageName ?? '$savedNomor.jpg',
          spkNomor: savedNomor,
          cabang: cab,
          type: 'MAIN',
        );
        if (!up.success) mainUploadError = up.message;
      }

      if (_accImageBytes != null) {
        final up = await repo.uploadAttachment(
          bytes: _accImageBytes!,
          filename: _accImageName ?? '$savedNomor-acc.jpg',
          spkNomor: savedNomor,
          cabang: cab,
          type: 'ACC',
        );
        if (!up.success) accUploadError = up.message;
      }

      if (!mounted) return;
      if (accUploadError != null) {
        AppToast.error(
          context,
          'SO $savedNomor tersimpan, TAPI bukti persetujuan customer GAGAL terupload: $accUploadError. Mohon buka ulang & upload ulang buktinya.',
        );
      } else if (mainUploadError != null) {
        AppToast.warning(
          context,
          'SO $savedNomor tersimpan, namun upload gambar desain gagal: $mainUploadError',
        );
      } else {
        AppToast.success(context, 'Sales Order $savedNomor berhasil disimpan.');
      }
      context.pop(true);
    } catch (e) {
      if (mounted) AppToast.error(context, 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalQtySize = _sizes.fold(0, (sum, s) => sum + s.qty);
    final totalQtyAlokasi = _alokasi.fold(0, (sum, a) => sum + a.jumlah);
    final missingFields = getSalesOrderMissingFields(
      _formData,
      isEditMode: _isEditMode,
      wasApprovedOnLoad: _wasApprovedOnLoad,
      hasAccImage: _accImageBytes != null,
      totalQtySize: totalQtySize,
      hasAlokasi: _alokasi.isNotEmpty,
      totalQtyAlokasi: totalQtyAlokasi,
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
              _isEditMode ? 'Edit Sales Order' : 'Buat Sales Order Baru',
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
                  ? 'No. SO: ${_formData['Nomor'] ?? widget.nomor ?? '-'}'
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
              context.go('/so');
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Ketentuan pengisian SO',
            icon: const Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            onPressed: _showKetentuanSo,
          ),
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
                    tab2Done: _mainImageBytes != null,
                    tab3Done: _alokasi.isNotEmpty,
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        SalesOrderTabSpesifikasi(
                          form: _formData,
                          isEdit: _isEditMode,
                          formVersion: _formVersion,
                          invalidFields: invalidFields,
                          divisiList: _divisiList,
                          joList: _joList,
                          pabrikList: _pabrikList,
                          kepentinganList: _kepentinganList,
                          spkInfo: _spkInfo,
                          isMapLocked: _isMapLocked,
                          isSjMemoLocked: _isSjMemoLocked,
                          onSelectPerusahaan: _pilihPerusahaan,
                          onSelectSales: _pilihSales,
                          isSalesLocked: _isSalesLocked,
                          onSelectMemoMap: _pilihMemoMap,
                          onSelectSjMemo: _pilihSjMemo,
                          onSelectRepeatSo: _pilihRepeatSo,
                          onSelectPenawaran: _pilihPenawaran,
                          onSelectInvDc: _pilihInvDc,
                          onValidateInvDc: _validateInvDc,
                          onChange: _onFieldChange,
                          getDatelineRange: _getDatelineRange,
                        ),
                        SalesOrderTabUkuran(
                          sizes: _sizes,
                          komponen: _komponen,
                          form: _formData,
                          isEdit: _isEditMode,
                          formVersion: _formVersion,
                          invalidFields: invalidFields,
                          onSyncToKetUkuran: _syncSizesToKetUkuran,
                          onLoadStandarUkuran: _loadStandarUkuran,
                          onStateChange: () => setState(() {}),
                          accImageBytes: _accImageBytes,
                          accImageName: _accImageName,
                          onPickAccBukti: (bytes, filename) {
                            setState(() {
                              _accImageBytes = bytes;
                              _accImageName = filename;
                            });
                          },
                          onChange: _onFieldChange,
                        ),
                        SalesOrderTabDesain(
                          form: _formData,
                          isEdit: _isEditMode,
                          formVersion: _formVersion,
                          mainImageBytes: _mainImageBytes,
                          mainImageName: _mainImageName,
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
                          onChange: _onFieldChange,
                        ),
                        SalesOrderTabAlokasi(
                          form: _formData,
                          alokasi: _alokasi,
                          invalidFields: invalidFields,
                          onStateChange: () => setState(() {}),
                          onSelectHistoryAlokasi: _pilihHistoryAlokasi,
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
          'Semua isian form Sales Order akan dikosongkan, kunci dokumen dibuka, dan dikembalikan ke awal.',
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
      _alokasi = [];
      _mainImageBytes = null;
      _mainImageName = null;
      _accImageBytes = null;
      _accImageName = null;
      _isMapLocked = false;
      _isSjMemoLocked = false;
      _wasApprovedOnLoad = false;
      _showValidationErrors = false;
      _currentTabIndex = 0;
      _formVersion++;
      _isLoading = true;
    });
    _tabController.animateTo(0);

    try {
      final repo = ref.read(salesOrderRepositoryProvider);
      final initSizes = await repo.getInitSizes();
      final initKomponen = await repo.getKomponenMaster();
      if (mounted) {
        _sizes = initSizes;
        _komponen = initKomponen;
      }
      await _loadJenisOrderAndSpecs('1');
      if (mounted) {
        AppToast.success(context, 'Isian SO berhasil direset');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, 'Gagal reset form SO: $e');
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

  /// Menampilkan ringkasan ketentuan pengisian SO agar aturan MAP,
  /// BAST, workshop, dan ACC tidak perlu ditebak oleh pengguna.
  void _showKetentuanSo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            expand: false,
            builder: (_, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Ketentuan Pengisian SO',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  _buildKetentuanItem(
                    icon: Icons.confirmation_number_outlined,
                    title: 'No. MAP / SJ Memo',
                    points: const [
                      'Jenis Order BU, WP, JS, dan JK: wajib isi No. MAP atau SJ Memo (cukup salah satu). Jenis Order lain boleh dikosongkan.',
                      'Pilih No. MAP: data SO (customer, sales, jenis order, spesifikasi, harga, dll.) terisi dari MAP. Jika MAP itu ada di satu SJ Memo saja, SJ Memo ikut terisi dan terkunci.',
                      'Pilih SJ Memo: pilih salah satu MAP di dalamnya (otomatis jika hanya satu). Data SO terisi dari MAP tersebut dan No. MAP terkunci.',
                      'Menghapus nomor yang dipilih juga menghapus nomor yang terisi otomatis. Data lain yang sudah tersalin tidak ikut terhapus.',
                      'Divisi Garmen (4): MAP yang dipakai harus sudah dibuatkan Cetak BAST.',
                    ],
                  ),
                  _buildKetentuanItem(
                    icon: Icons.repeat_rounded,
                    title: 'Repeat SO',
                    points: const [
                      'Opsional. Dipakai untuk pesanan ulang dengan menyalin data dari SO lama.',
                      'Yang disalin: nama, customer, sales, jenis order, spesifikasi, warna, harga, dan ukuran per size.',
                      'Jumlah pesanan dan qty per size dikosongkan, wajib diisi ulang.',
                      'No. MAP, SJ Memo, PO, tanggal, dan ACC tidak disalin. Repeat SO juga tidak menggantikan kewajiban No. MAP / SJ Memo.',
                      'Data yang sudah diisi akan tertimpa. Pilih Repeat SO lebih dulu, baru No. MAP.',
                      'Menghapus Repeat SO hanya menghapus nomor referensinya; data yang tersalin tetap ada.',
                    ],
                  ),
                  _buildKetentuanItem(
                    icon: Icons.straighten_rounded,
                    title: 'Divisi MMT (5) & Spanduk (1)',
                    points: const [
                      'Detail size tidak dipakai; acuan qty adalah luas.',
                      'Panjang dan Lebar wajib diisi dan harus lebih besar dari 0.',
                    ],
                  ),
                  _buildKetentuanItem(
                    icon: Icons.event_available_rounded,
                    title: 'Dateline / Batas Waktu',
                    points: [
                      'Dateline PO harus >= Tanggal PO.',
                      'Rangkaian tanggal ditetapkan oleh sistem berdasarkan Divisi, Jenis Order, dan Status Kerja.',
                      'Jika dateline di luar rentang yang ditetapkan, sistem menolak penyimpanan dengan pesan error.',
                      'Khusus TOP URGENT: dateline sebelum batas minimum memerlukan ACC kepentingan.',
                    ],
                  ),
                  // _buildKetentuanItem(
                  //   icon: Icons.factory_outlined,
                  //   title: 'Workshop',
                  //   points: const [
                  //     'Workshop adalah workshop pengerjaan (SPK), bukan workshop dokumen rencana.',
                  //     'Saat menarik MAP: memakai Workshop SPK MAP; jika kosong memakai Workshop MAP.',
                  //   ],
                  // ),
                  _buildKetentuanItem(
                    icon: Icons.verified_user_outlined,
                    title: 'ACC (Persetujuan Customer)',
                    points: const [
                      'Wajib bila SO dibuat tanpa MAP, kecuali Divisi Kaosan (3).',
                      'Tanggal persetujuan dan bukti screenshot ACC wajib dilampirkan.',
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildKetentuanItem({
    required IconData icon,
    required String title,
    required List<String> points,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      size: 5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMissingSheet(List<FormCheckItem> missingFields) {
    const tabNames = ['SO', 'Lain-lain & ACC', 'Desain', 'Alokasi'];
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
                          text: 'Lain-lain ➔',
                          width: double.infinity,
                          height: 44,
                          onPressed: _isSaving ? null : () => _goToTab(1),
                        );
                      }

                      final backLabel = switch (_currentTabIndex) {
                        1 => 'SO',
                        2 => 'Lain-lain',
                        _ => 'Desain',
                      };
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
                                : _currentTabIndex == 2
                                ? Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                              horizontal: 6,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            side: const BorderSide(
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          onPressed: _isSaving
                                              ? null
                                              : () => _goToTab(3),
                                          child: const Text(
                                            'Alokasi ➔',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                              color: AppColors.primary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: AppButton(
                                          text: _isEditMode
                                              ? 'Simpan'
                                              : 'Simpan SO',
                                          icon: Icons.send_rounded,
                                          isLoading: _isSaving,
                                          height: 44,
                                          onPressed: () => _validateAndSave(),
                                        ),
                                      ),
                                    ],
                                  )
                                : AppButton(
                                    text: _isEditMode
                                        ? 'Simpan Perubahan'
                                        : 'Simpan SO',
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
    required bool tab3Done,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _buildStepItem(
            1,
            'SO',
            _currentTabIndex == 0,
            tab0Done,
            () => _goToTab(0),
          ),
          _buildStepLine(_currentTabIndex >= 1),
          _buildStepItem(
            2,
            'Ukuran',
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
          _buildStepLine(_currentTabIndex >= 3),
          _buildStepItem(
            4,
            'Alokasi',
            _currentTabIndex == 3,
            tab3Done,
            () => _goToTab(3),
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

  Future<Map<String, dynamic>?> _getDatelineRange() async {
    final repo = ref.read(salesOrderRepositoryProvider);
    final divisi = _formData['Divisi']?.toString() ?? '1';
    final joKode = (_formData['JoKode']?.toString().toUpperCase().trim() ?? '');
    final kepentingan =
        _formData['StatusKerja']?.toString().toUpperCase() ?? 'STANDART';
    return await repo.getDatelineLimits(
      divisi: divisi,
      joKode: joKode,
      kepentingan: kepentingan,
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
