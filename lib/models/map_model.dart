import '../core/constants/app_constants.dart';

class MapListItem {
  final String nomor;
  final String mo;
  final String cmo;
  final String tanggal;
  final String dateline;
  final String tglBast;
  final int selisihBastMap;
  final String beritaAcara;
  final String divisi;
  final int divisiKode;
  final String cab;
  final String workshop;
  final String workshopSpk;
  final String aktif;
  final String nama;
  final String suratJalan;
  final String ukuran;
  final double panjang;
  final double lebar;
  final String gramasi;
  final double qtyPesanan;
  final String kain;
  final String finishing;
  final int jumlah;
  final int kirim;
  final String customer;
  final int rencana;
  final String tipe;
  final double? harga;
  final double? hargaRiil;
  final double? nominal;
  final String salesman;
  final String created;
  final int revisi;
  final String noReferensi;
  final String mhNomor;
  final String nomorPo;
  final String estimasiJadi;
  final String closeStatus;
  final String spk;
  final String ngedit;
  final String designBaru;
  final String designDone;
  final String keterangan;
  final String accCustomer;
  final String accTanggal;

  const MapListItem({
    required this.nomor,
    this.mo = '',
    this.cmo = '',
    this.tanggal = '',
    this.dateline = '',
    this.tglBast = '',
    this.selisihBastMap = 0,
    this.beritaAcara = 'BELUM',
    this.divisi = '',
    this.divisiKode = 1,
    this.cab = '',
    this.workshop = '',
    this.workshopSpk = '',
    this.aktif = 'Y',
    this.nama = '',
    this.suratJalan = '',
    this.ukuran = '',
    this.panjang = 0.0,
    this.lebar = 0.0,
    this.gramasi = '',
    this.qtyPesanan = 0.0,
    this.kain = '',
    this.finishing = '',
    this.jumlah = 0,
    this.kirim = 0,
    this.customer = '',
    this.rencana = 0,
    this.tipe = '',
    this.harga,
    this.hargaRiil,
    this.nominal,
    this.salesman = '',
    this.created = '',
    this.revisi = 0,
    this.noReferensi = '',
    this.mhNomor = '',
    this.nomorPo = '',
    this.estimasiJadi = '',
    this.closeStatus = 'N',
    this.spk = '',
    this.ngedit = '',
    this.designBaru = 'N',
    this.designDone = 'N',
    this.keterangan = '',
    this.accCustomer = 'N',
    this.accTanggal = '',
  });

  bool get isClosed => closeStatus == 'Y';
  bool get isCmoApproved => cmo.trim().isNotEmpty;
  bool get isBastDone => beritaAcara == 'SUDAH';
  bool get hasSuratJalan => suratJalan.trim().isNotEmpty;

  factory MapListItem.fromJson(Map<String, dynamic> json) {
    return MapListItem(
      nomor: json['Nomor']?.toString() ?? '',
      mo: json['MO']?.toString() ?? '',
      cmo: json['CMO']?.toString() ?? '',
      tanggal: json['Tanggal']?.toString() ?? '',
      dateline: json['Dateline']?.toString() ?? '',
      tglBast: json['TglBast']?.toString() ?? '',
      selisihBastMap: (json['SelisihBastMap'] as num?)?.toInt() ?? 0,
      beritaAcara: json['Berita_Acara']?.toString() ?? 'BELUM',
      divisi: json['Divisi']?.toString() ?? '',
      divisiKode: (json['DivisiKode'] as num?)?.toInt() ?? 1,
      cab: json['Cab']?.toString() ?? '',
      workshop: json['Workshop']?.toString() ?? '',
      workshopSpk: json['WorkshopSPK']?.toString() ?? '',
      aktif: json['Aktif']?.toString() ?? 'Y',
      nama: json['Nama']?.toString() ?? '',
      suratJalan: json['Surat_Jalan']?.toString() ?? '',
      ukuran: json['Ukuran']?.toString() ?? '',
      panjang: (json['Panjang'] as num?)?.toDouble() ?? 0.0,
      lebar: (json['Lebar'] as num?)?.toDouble() ?? 0.0,
      gramasi: json['Gramasi']?.toString() ?? '',
      qtyPesanan: (json['QtyPesanan'] as num?)?.toDouble() ?? 0.0,
      kain: json['Kain']?.toString() ?? '',
      finishing: json['Finishing']?.toString() ?? '',
      jumlah: (json['Jumlah'] as num?)?.toInt() ?? 0,
      kirim: (json['Kirim'] as num?)?.toInt() ?? 0,
      customer: json['Customer']?.toString() ?? '',
      rencana: (json['Rencana'] as num?)?.toInt() ?? 0,
      tipe: json['Tipe']?.toString() ?? '',
      harga: (json['Harga'] as num?)?.toDouble(),
      hargaRiil: (json['HargaRiil'] as num?)?.toDouble(),
      nominal: (json['Nominal'] as num?)?.toDouble(),
      salesman: json['Salesman']?.toString() ?? '',
      created: json['Created']?.toString() ?? '',
      revisi: (json['Revisi'] as num?)?.toInt() ?? 0,
      noReferensi: json['NoReferensi']?.toString() ?? '',
      mhNomor: json['MhNomor']?.toString() ?? '',
      nomorPo: json['NomorPO']?.toString() ?? '',
      estimasiJadi: json['EstimasiJadi']?.toString() ?? '',
      closeStatus: json['CloseStatus']?.toString() ?? 'N',
      spk: json['SPK']?.toString() ?? '',
      ngedit: json['Ngedit']?.toString() ?? '',
      designBaru: json['Design_Baru']?.toString() ?? 'N',
      designDone: json['Design_Done']?.toString() ?? 'N',
      keterangan: json['Keterangan']?.toString() ?? '',
      accCustomer: json['AccCustomer']?.toString() ?? 'N',
      accTanggal: json['AccTanggal']?.toString() ?? '',
    );
  }
}

class MapSizeItem {
  String no;
  String size;
  int qty;
  double lb;
  double pb;

  MapSizeItem({
    required this.no,
    required this.size,
    this.qty = 0,
    this.lb = 0.0,
    this.pb = 0.0,
  });

  factory MapSizeItem.fromJson(Map<String, dynamic> json) {
    return MapSizeItem(
      no: json['no']?.toString() ?? json['mspks_no']?.toString() ?? '',
      size: json['size']?.toString() ?? json['mspks_size']?.toString() ?? '',
      qty: (json['qty'] ?? json['mspks_qty'] as num?)?.toInt() ?? 0,
      lb: (json['lb'] ?? json['mspks_a'] as num?)?.toDouble() ?? 0.0,
      pb: (json['pb'] ?? json['mspks_b'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'no': no,
        'size': size,
        'qty': qty,
        'lb': lb,
        'pb': pb,
      };

  static List<MapSizeItem> deduplicate(Iterable<MapSizeItem> items) {
    final result = <MapSizeItem>[];
    final seen = <String>{};
    for (final item in items) {
      final key = item.size.trim().toUpperCase();
      if (key.isEmpty) continue;
      if (!seen.contains(key)) {
        seen.add(key);
        result.add(item);
      } else if (item.qty > 0) {
        final idx = result.indexWhere((p) => p.size.trim().toUpperCase() == key);
        if (idx != -1 && result[idx].qty == 0) {
          result[idx] = item;
        }
      }
    }
    return result;
  }
}

class MapKomponenItem {
  String kode;
  String nama;
  bool pakai;
  String ket;

  MapKomponenItem({
    required this.kode,
    required this.nama,
    this.pakai = false,
    this.ket = '',
  });

  factory MapKomponenItem.fromJson(Map<String, dynamic> json) {
    final pakaiVal = json['pakai'] ?? json['mkk_pakai'];
    return MapKomponenItem(
      kode: json['kode']?.toString() ?? json['mkk_kode']?.toString() ?? '',
      nama: json['nama']?.toString() ?? json['mkk_nama']?.toString() ?? '',
      pakai: pakaiVal == true || pakaiVal == 1 || pakaiVal == 'Y' || pakaiVal == 'true',
      ket: json['ket']?.toString() ?? json['mkk_ket']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'kode': kode,
        'nama': nama,
        'pakai': pakai,
        'ket': ket,
      };
}

class MapDuplikatItem {
  final String nomor;
  final String tglFormatted;
  final String joKode;

  MapDuplikatItem({
    required this.nomor,
    required this.tglFormatted,
    required this.joKode,
  });

  factory MapDuplikatItem.fromJson(Map<String, dynamic> json) {
    return MapDuplikatItem(
      nomor: json['mspk_nomor']?.toString() ?? '',
      tglFormatted: json['tgl_formatted']?.toString() ?? '',
      joKode: json['mspk_jo_kode']?.toString() ?? '',
    );
  }
}

class MapSpkInformasi {
  final List<String> panjang;
  final List<String> lebar;
  final List<String> bahan;
  final List<String> gramasi;
  final List<String> finishing;

  const MapSpkInformasi({
    this.panjang = const [],
    this.lebar = const [],
    this.bahan = const [],
    this.gramasi = const [],
    this.finishing = const [],
  });

  factory MapSpkInformasi.fromJson(Map<String, dynamic> json) {
    List<String> toStrList(dynamic val) {
      if (val is List) {
        return val.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return MapSpkInformasi(
      panjang: toStrList(json['PANJANG']),
      lebar: toStrList(json['LEBAR']),
      bahan: toStrList(json['BAHAN']),
      gramasi: toStrList(json['GRAMASI']),
      finishing: toStrList(json['FINISHING']),
    );
  }
}

class MapDetailData {
  final Map<String, dynamic> raw;
  final List<MapSizeItem> sizes;
  final List<MapKomponenItem> komponen;
  final String statusEdit;
  final int urutPin;
  final bool isTutupBuku;
  final String nopoAcc;

  MapDetailData({
    required this.raw,
    required this.sizes,
    required this.komponen,
    this.statusEdit = '',
    this.urutPin = 0,
    this.isTutupBuku = false,
    this.nopoAcc = '',
  });

  String _str(List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = raw[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return fallback;
  }

  num _numVal(List<String> keys, [num fallback = 0]) {
    for (final k in keys) {
      final v = raw[k];
      if (v is num) return v;
      if (v != null) {
        final parsed = num.tryParse(v.toString());
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  String get nomor => _str(['mspk_nomor', 'MSPK_Nomor', 'Nomor']);
  String get tanggal => _str(['Tanggal', 'mspk_tanggal', 'Mspk_Tanggal']);
  String get dateline => _str(['DateLine', 'Dateline', 'mspk_dateline', 'Mspk_dateline']);
  String get nama => _str(['mspk_nama', 'Mspk_nama', 'Nama']);
  String get nama2 => _str(['mspk_nama2']);
  String get cusKode => _str(['mspk_cus_kode', 'Mspk_cus_kode', 'CusKode']);
  String get cusNama => _str(['cus_nama', 'Customer']);
  String get cusPerfect => _str(['cus_perfect'], 'N');
  String get perushKode => _str(['mspk_perush_kode', 'PerushKode']);
  String get perushNama => _str(['perush_nama']);
  String get salKode => _str(['mspk_sal_kode', 'SalesKode']);
  String get salNama => _str(['sal_nama', 'Salesman']);
  String get joKode => _str(['mspk_jo_kode', 'MSpk_jo_kode', 'JoKode']);
  String get joNama => _str(['jo_nama']);
  String get divisi => _str(['Divisi', 'mspk_divisi_nama', 'mspk_divisi']);
  String get cab => _str(['mspk_cab', 'Cab']);
  String get cab2 => _str(['mspk_cab2']);
  String get workshop => _str(['mspk_workshop', 'Mspk_workshop', 'Workshop']);
  String get statusKerja => _str(['mspk_status_kerja', 'mspk_statuskerja'], 'Normal');
  String get tipeSpk => _str(['mspk_tipe', 'Tipe']);
  String get rencanaSize => _str(['mspk_rencana_size']);

  double get panjang => _numVal(['mspk_panjang', 'Panjang']).toDouble();
  double get lebar => _numVal(['mspk_lebar', 'Lebar']).toDouble();
  String get ukuran => _str(['mspk_ukuran', 'Mspk_ukuran', 'Ukuran']);
  String get bahan => _str(['mspk_bahan', 'mspk_kain', 'Mspk_kain', 'Kain']);
  String get gramasi => _str(['mspk_gramasi', 'Gramasi']);
  String get finishing => _str(['mspk_finishing', 'Mspk_finishing', 'Finishing']);
  bool get sablon => _str(['mspk_sablon']) == 'Y';
  bool get bordir => _str(['mspk_bordir']) == 'Y';
  bool get sublim => _str(['mspk_sublim']) == 'Y';

  double get harga => _numVal(['mspk_harga', 'Mspk_harga', 'Harga']).toDouble();
  double get hargaRiil => _numVal(['mspk_hargariil', 'HargaRiil']).toDouble();
  int get jumlah => _numVal(['mspk_jumlah', 'Mspk_jumlah', 'Jumlah']).toInt();
  int get rencanaOrder => _numVal(['mspk_rencana_order', 'Mspk_rencana_order', 'Rencana']).toInt();
  double get nominal => _numVal(['mspk_nominal', 'Nominal']).toDouble();

  String get nomorPo => _str(['mspk_po', 'mspk_nomor_po', 'NomorPO']);
  String get tglPo => _str(['TglPO', 'mspk_tgl_po']);
  bool get isAccCustomer => _str(['mspk_acc_customer', 'AccCustomer']) == 'Y';
  String get accTanggal => _str(['AccTanggal', 'mspk_acc_tanggal']);

  int get revisiNo => _numVal(['mspk_revisi_no', 'Revisi']).toInt();
  String get tipeRevisi => _str(['mspk_tipe_revisi']);
  String get ketRevisi => _str(['mspk_ket_revisi', 'mspk_revisi_note']);
  String get keterangan => _str(['mspk_keterangan', 'Mspk_keterangan', 'Keterangan']);
  String get catatan => _str(['mspk_catatan']);

  bool get isClosed => _str(['mspk_close', 'CloseStatus']) == 'Y';
  bool get isDesignBaru => _str(['mspk_newdesign', 'Design_Baru']) == 'Y';
  bool get isDesignDone => _str(['mspk_designdone', 'Design_Done']) == 'Y';
  bool get isCmoApproved => _str(['mspk_cmo', 'mspk_cmo_user', 'CMO']).isNotEmpty;
  String get cmoUser => _str(['mspk_cmo_user', 'mspk_cmo', 'CMO']);
  String get tglCmo => _str(['mspk_tgl_cmo']);
  String get beritaAcara => _str(['mspk_bast']).isNotEmpty ? 'SUDAH' : _str(['Berita_Acara'], 'BELUM');
  String get suratJalan => _str(['mspk_surat_jalan', 'Surat_Jalan']);

  String get mhNomor => _str(['mspk_mh_nomor', 'MhNomor']);
  String get penNomor => _str(['mspk_pen_nomor']);
  String get penId => _str(['mspk_pen_id', 'PenawaranId', 'pen_id']);
  String get spkNomor => _str(['spk_nomor', 'SPK']);
  String get spkLama => _str(['mspk_spk_lama', 'mspk_referensi', 'NoReferensi']);

  String get userCreate => _str(['user_create']);
  String get dateCreate => _str(['CreatedFormatted', 'date_create', 'Created']);

  int get totalSizeQty => sizes.fold(0, (sum, s) => sum + s.qty);
  int get divisiKode => int.tryParse(divisi) ?? 1;

  List<String> get imageCandidates {
    final rawCandidates = raw['imageCandidates'];
    final b = ApiConfig.imageBaseUrl;
    if (rawCandidates is List && rawCandidates.isNotEmpty) {
      return rawCandidates
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .map((e) => e.startsWith('http://') || e.startsWith('https://')
              ? e
              : (e.startsWith('/') ? '$b$e' : '$b/$e'))
          .toList();
    }
    return [mainImageUrl()];
  }

  String mainImageUrl([String? base]) {
    final b = base ?? ApiConfig.imageBaseUrl;
    final direct = raw['imageUrl']?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      if (direct.startsWith('http://') || direct.startsWith('https://')) return direct;
      return direct.startsWith('/') ? '$b$direct' : '$b/$direct';
    }
    final c = cab.isNotEmpty ? cab : 'HO-';
    return '$b/images/$c/map/$nomor.jpg';
  }

  String poImageUrl([String? base]) {
    final b = base ?? ApiConfig.imageBaseUrl;
    final direct = raw['poImageUrl']?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      if (direct.startsWith('http://') || direct.startsWith('https://')) return direct;
      return direct.startsWith('/') ? '$b$direct' : '$b/$direct';
    }
    final c = cab.isNotEmpty ? cab : 'HO-';
    return '$b/images/$c/map/$nomor-po.jpg';
  }

  String accImageUrl([String? base]) {
    final b = base ?? ApiConfig.imageBaseUrl;
    final direct = raw['accImageUrl']?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      if (direct.startsWith('http://') || direct.startsWith('https://')) return direct;
      return direct.startsWith('/') ? '$b$direct' : '$b/$direct';
    }
    final c = cab.isNotEmpty ? cab : 'HO-';
    return '$b/images/$c/map/$nomor-acc.jpg';
  }

  factory MapDetailData.fromJson(Map<String, dynamic> json) {
    final sizesRaw = (json['Sizes'] ?? json['sizes']) as List? ?? [];
    final kompRaw = (json['Komponen'] ?? json['komponen']) as List? ?? [];

    return MapDetailData(
      raw: json,
      sizes: MapSizeItem.deduplicate(
        sizesRaw
            .whereType<Map>()
            .map((s) => MapSizeItem.fromJson(Map<String, dynamic>.from(s))),
      ),
      komponen: kompRaw
          .whereType<Map>()
          .map((k) => MapKomponenItem.fromJson(Map<String, dynamic>.from(k)))
          .toList(),
      statusEdit: json['StatusEdit']?.toString() ?? json['statusEdit']?.toString() ?? '',
      urutPin: (json['UrutPin'] ?? json['urutPin'] as num?)?.toInt() ?? 0,
      isTutupBuku: json['isTutupBuku'] == true || json['isTutupBuku'] == 1,
      nopoAcc: json['nopo_acc']?.toString() ?? json['nopoAcc']?.toString() ?? '',
    );
  }
}
