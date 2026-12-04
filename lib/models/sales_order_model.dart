import '../core/constants/app_constants.dart';

int? _tryParseInt(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return num.tryParse(v.toString().trim())?.toInt();
}

double? _tryParseDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

class SalesOrderListItem {
  final String nomor;
  final String mo;
  final String cmo;
  final String tglApproveCmo;
  final String tanggal;
  final String dateline;
  final String kepentingan;
  final String divisi;
  final int divisiKode;
  final String kodeCustomer;
  final String customer;
  final String nama;
  final String ukuran;
  final String cab;
  final String workshop;
  final String pending;
  final String ketPending;
  final String tipe;
  final double panjang;
  final double lebar;
  final String gramasi;
  final String kain;
  final String finishing;
  final double? harga;
  final String created;
  final int pesan;
  final int kirim;
  final int kurang;
  final String sales;
  final String groupCustomer;
  final String po;
  final String ketPo;
  final String datePo;
  final String datelinePo;
  final String status;
  final int closeStatus;
  final String alasanClose;
  final String noPenawaran;
  final String map;
  final String repeat;
  final String aktif;
  final int isSo;
  final String spkPpic;
  final String tglSpkPpic;
  final int spkPpicClose;
  final String pinAcc;
  final String pinDipakai;
  final String ngedit;
  final String designBaru;
  final String designDone;
  final String keterangan;
  final bool hasSpkPpic;
  final bool hasSj;

  const SalesOrderListItem({
    required this.nomor,
    this.mo = '',
    this.cmo = '',
    this.tglApproveCmo = '',
    this.tanggal = '',
    this.dateline = '',
    this.kepentingan = 'Normal',
    this.divisi = '',
    this.divisiKode = 1,
    this.kodeCustomer = '',
    this.customer = '',
    this.nama = '',
    this.ukuran = '',
    this.cab = '',
    this.workshop = '',
    this.pending = '',
    this.ketPending = '',
    this.tipe = '',
    this.panjang = 0.0,
    this.lebar = 0.0,
    this.gramasi = '',
    this.kain = '',
    this.finishing = '',
    this.harga,
    this.created = '',
    this.pesan = 0,
    this.kirim = 0,
    this.kurang = 0,
    this.sales = '',
    this.groupCustomer = '',
    this.po = '',
    this.ketPo = '',
    this.datePo = '',
    this.datelinePo = '',
    this.status = 'Open',
    this.closeStatus = 0,
    this.alasanClose = '',
    this.noPenawaran = '',
    this.map = '',
    this.repeat = '',
    this.aktif = 'Y',
    this.isSo = 1,
    this.spkPpic = '',
    this.tglSpkPpic = '',
    this.spkPpicClose = 0,
    this.pinAcc = '',
    this.pinDipakai = '',
    this.ngedit = '',
    this.designBaru = 'N',
    this.designDone = 'N',
    this.keterangan = '',
    this.hasSpkPpic = false,
    this.hasSj = false,
  });

  bool get isClosed => closeStatus == 1 || status.toLowerCase().contains('closed');
  bool get isCmoApproved => cmo.trim().isNotEmpty;
  bool get isAktif => aktif == 'Y';

  factory SalesOrderListItem.fromJson(Map<String, dynamic> json) {
    return SalesOrderListItem(
      nomor: json['Nomor']?.toString() ?? '',
      mo: json['MO']?.toString() ?? '',
      cmo: json['CMO']?.toString() ?? '',
      tglApproveCmo: json['TglApproveCmo']?.toString() ?? '',
      tanggal: json['Tanggal']?.toString() ?? '',
      dateline: json['Dateline']?.toString() ?? '',
      kepentingan: json['Kepentingan']?.toString() ?? 'Normal',
      divisi: json['Divisi']?.toString() ?? '',
      divisiKode: _tryParseInt(json['DivisiKode']) ?? 1,
      kodeCustomer: json['KodeCustomer']?.toString() ?? '',
      customer: json['Customer']?.toString() ?? '',
      nama: json['Nama']?.toString() ?? '',
      ukuran: json['Ukuran']?.toString() ?? '',
      cab: json['Cab']?.toString() ?? '',
      workshop: json['Workshop']?.toString() ?? '',
      pending: json['Pending']?.toString() ?? '',
      ketPending: json['KetPending']?.toString() ?? '',
      tipe: json['Tipe']?.toString() ?? '',
      panjang: _tryParseDouble(json['Panjang']) ?? 0.0,
      lebar: _tryParseDouble(json['Lebar']) ?? 0.0,
      gramasi: json['Gramasi']?.toString() ?? '',
      kain: json['Kain']?.toString() ?? '',
      finishing: json['Finishing']?.toString() ?? '',
      harga: _tryParseDouble(json['Harga']),
      created: json['Created']?.toString() ?? '',
      pesan: _tryParseInt(json['Pesan']) ?? 0,
      kirim: _tryParseInt(json['Kirim']) ?? 0,
      kurang: _tryParseInt(json['Kurang']) ?? 0,
      sales: json['Sales']?.toString() ?? '',
      groupCustomer: json['GroupCustomer']?.toString() ?? '',
      po: json['PO']?.toString() ?? '',
      ketPo: json['KetPO']?.toString() ?? '',
      datePo: json['DatePO']?.toString() ?? '',
      datelinePo: json['DatelinePO']?.toString() ?? '',
      status: json['Status']?.toString() ?? 'Open',
      closeStatus: _tryParseInt(json['CloseStatus']) ?? 0,
      alasanClose: json['AlasanClose']?.toString() ?? '',
      noPenawaran: json['NoPenawaran']?.toString() ?? '',
      map: json['MAP']?.toString() ?? '',
      repeat: json['Repeat']?.toString() ?? '',
      aktif: json['Aktif']?.toString() ?? 'Y',
      isSo: _tryParseInt(json['is_so']) ?? 1,
      spkPpic: json['SpkPpic']?.toString() ?? '',
      tglSpkPpic: json['TglSpkPpic']?.toString() ?? '',
      spkPpicClose: _tryParseInt(json['SpkPpicClose']) ?? 0,
      pinAcc: json['pin_acc']?.toString() ?? '',
      pinDipakai: json['pin_dipakai']?.toString() ?? '',
      ngedit: json['Ngedit']?.toString() ?? '',
      designBaru: json['Design_Baru']?.toString() ?? 'N',
      designDone: json['Design_Done']?.toString() ?? 'N',
      keterangan: json['Keterangan']?.toString() ?? '',
      hasSpkPpic: _tryParseInt(json['HasSpkPpic']) == 1,
      hasSj: _tryParseInt(json['HasSj']) == 1,
    );
  }
}

class SalesOrderSizeItem {
  String size;
  int qty;
  double ld;
  double pb;
  double plPendek;
  double plPanjang;
  double pBahu;
  double lLengan;
  double lManset;
  double lPinggang;
  double pCelana;
  double lPanggul;
  double lPaha;
  double pesak;
  double lLutut;
  double lBawah;
  bool adaStandar;

  SalesOrderSizeItem({
    required this.size,
    this.qty = 0,
    this.ld = 0.0,
    this.pb = 0.0,
    this.plPendek = 0.0,
    this.plPanjang = 0.0,
    this.pBahu = 0.0,
    this.lLengan = 0.0,
    this.lManset = 0.0,
    this.lPinggang = 0.0,
    this.pCelana = 0.0,
    this.lPanggul = 0.0,
    this.lPaha = 0.0,
    this.pesak = 0.0,
    this.lLutut = 0.0,
    this.lBawah = 0.0,
    this.adaStandar = false,
  });

  factory SalesOrderSizeItem.fromJson(Map<String, dynamic> json) {
    return SalesOrderSizeItem(
      size: json['size']?.toString() ?? json['sos_size']?.toString() ?? json['spks_size']?.toString() ?? '',
      qty: _tryParseInt(json['qty'] ?? json['sos_qty'] ?? json['spks_qty']) ?? 0,
      ld: _tryParseDouble(json['ld'] ?? json['sos_ld'] ?? json['spks_ld']) ?? 0.0,
      pb: _tryParseDouble(json['pb'] ?? json['sos_pb'] ?? json['spks_pb'] ?? json['spks_b']) ?? 0.0,
      plPendek: _tryParseDouble(json['pl_pendek'] ?? json['sos_pl_pendek'] ?? json['spks_pl_pendek']) ?? 0.0,
      plPanjang: _tryParseDouble(json['pl_panjang'] ?? json['sos_pl_panjang'] ?? json['spks_pl_panjang']) ?? 0.0,
      pBahu: _tryParseDouble(json['p_bahu'] ?? json['sos_p_bahu'] ?? json['spks_p_bahu']) ?? 0.0,
      lLengan: _tryParseDouble(json['l_lengan'] ?? json['sos_l_lengan'] ?? json['spks_l_lengan']) ?? 0.0,
      lManset: _tryParseDouble(json['l_manset'] ?? json['sos_l_manset'] ?? json['spks_l_manset']) ?? 0.0,
      lPinggang: _tryParseDouble(json['l_pinggang'] ?? json['sos_l_pinggang'] ?? json['spks_l_pinggang']) ?? 0.0,
      pCelana: _tryParseDouble(json['p_celana'] ?? json['sos_p_celana'] ?? json['spks_p_celana']) ?? 0.0,
      lPanggul: _tryParseDouble(json['l_panggul'] ?? json['sos_l_panggul'] ?? json['spks_l_panggul']) ?? 0.0,
      lPaha: _tryParseDouble(json['l_paha'] ?? json['sos_l_paha'] ?? json['spks_l_paha']) ?? 0.0,
      pesak: _tryParseDouble(json['pesak'] ?? json['sos_pesak'] ?? json['spks_pesak']) ?? 0.0,
      lLutut: _tryParseDouble(json['l_lutut'] ?? json['sos_l_lutut'] ?? json['spks_l_lutut']) ?? 0.0,
      lBawah: _tryParseDouble(json['l_bawah'] ?? json['sos_l_bawah'] ?? json['spks_l_bawah']) ?? 0.0,
      adaStandar: json['adaStandar'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'size': size,
        'qty': qty,
        'ld': ld,
        'pb': pb,
        'pl_pendek': plPendek,
        'pl_panjang': plPanjang,
        'p_bahu': pBahu,
        'l_lengan': lLengan,
        'l_manset': lManset,
        'l_pinggang': lPinggang,
        'p_celana': pCelana,
        'l_panggul': lPanggul,
        'l_paha': lPaha,
        'pesak': pesak,
        'l_lutut': lLutut,
        'l_bawah': lBawah,
      };

  static List<SalesOrderSizeItem> deduplicate(Iterable<SalesOrderSizeItem> items) {
    final result = <SalesOrderSizeItem>[];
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

class SalesOrderKomponenItem {
  String kode;
  String nama;
  bool pakai;
  String ket;

  SalesOrderKomponenItem({
    required this.kode,
    required this.nama,
    this.pakai = false,
    this.ket = '',
  });

  factory SalesOrderKomponenItem.fromJson(Map<String, dynamic> json) {
    final pakaiVal = json['pakai'] ?? json['skk_pakai'];
    return SalesOrderKomponenItem(
      kode: json['kode']?.toString() ?? json['skk_kode']?.toString() ?? '',
      nama: json['nama']?.toString() ?? json['skk_nama']?.toString() ?? '',
      pakai: pakaiVal == true || pakaiVal == 1 || pakaiVal == 'Y' || pakaiVal == 'true',
      ket: json['ket']?.toString() ?? json['skk_ket']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'kode': kode,
        'nama': nama,
        'pakai': pakai,
        'ket': ket,
      };
}

class SalesOrderAlokasiItem {
  int urut;
  String alamat;
  String toko;
  String kota;
  String person;
  String hp;
  int jumlah;

  SalesOrderAlokasiItem({
    this.urut = 1,
    this.alamat = '',
    this.toko = '',
    this.kota = '',
    this.person = '',
    this.hp = '',
    this.jumlah = 0,
  });

  factory SalesOrderAlokasiItem.fromJson(Map<String, dynamic> json) {
    return SalesOrderAlokasiItem(
      urut: _tryParseInt(json['urut'] ?? json['soa_urut']) ?? 1,
      alamat: json['alamat']?.toString() ?? json['soa_alamat']?.toString() ?? '',
      toko: json['toko']?.toString() ?? json['soa_toko']?.toString() ?? '',
      kota: json['kota']?.toString() ?? json['soa_kota']?.toString() ?? '',
      person: json['person']?.toString() ?? json['soa_person']?.toString() ?? '',
      hp: json['hp']?.toString() ?? json['soa_hp']?.toString() ?? '',
      jumlah: _tryParseInt(json['jumlah'] ?? json['soa_jumlah']) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'urut': urut,
        'alamat': alamat,
        'toko': toko,
        'kota': kota,
        'person': person,
        'hp': hp,
        'jumlah': jumlah,
      };
}

class SalesOrderDetailData {
  final Map<String, dynamic> header;
  final List<SalesOrderSizeItem> sizes;
  final List<SalesOrderKomponenItem> komponen;
  final List<SalesOrderAlokasiItem> alokasi;
  final String ketKomponenText;

  SalesOrderDetailData({
    required this.header,
    required this.sizes,
    required this.komponen,
    required this.alokasi,
    this.ketKomponenText = '',
  });

  String _str(List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = header[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return fallback;
  }

  num _numVal(List<String> keys, [num fallback = 0]) {
    for (final k in keys) {
      final v = header[k];
      if (v is num) return v;
      if (v != null) {
        final parsed = num.tryParse(v.toString());
        if (parsed != null) return parsed;
      }
    }
    return fallback;
  }

  String get nomor => _str(['spk_nomor', 'so_nomor', 'Nomor']);
  String get tanggal => _str(['spk_tanggal', 'so_tanggal', 'Tanggal']);
  String get dateline => _str(['spk_dateline', 'so_dateline', 'Dateline']);
  String get nama => _str(['spk_nama', 'so_nama', 'Nama']);
  String get nama2 => _str(['spk_nama2', 'so_nama2']);
  String get cusKode => _str(['spk_cus_kode', 'so_cus_kode', 'KodeCustomer']);
  String get cusNama => _str(['Customer', 'cus_nama']);
  String get perushKode => _str(['spk_perush_kode', 'so_perush_kode', 'PerushKode']);
  String get perushNama => _str(['NamaPerusahaan', 'perush_nama']);
  String get salKode => _str(['spk_sal_kode', 'so_sal_kode', 'SalesKode']);
  String get salNama => _str(['Sales', 'sal_nama']);
  String get joKode => _str(['spk_jo_kode', 'so_jo_kode', 'JoKode']);
  String get joNama => _str(['JenisOrder', 'jo_nama']);
  String get divisi => _str(['Divisi', 'spk_divisi', 'so_divisi']);
  String get cab => _str(['spk_cab', 'so_cab', 'Cab']);
  String get workshop => _str(['spk_workshop', 'so_workshop', 'Workshop']);
  String get statusKerja => _str(['spk_statuskerja', 'so_statuskerja', 'Kepentingan'], 'Normal');
  String get tipe => _str(['spk_tipe', 'so_tipe', 'Tipe']);

  double get panjang => _numVal(['spk_panjang', 'so_panjang', 'Panjang']).toDouble();
  double get lebar => _numVal(['spk_lebar', 'so_lebar', 'Lebar']).toDouble();
  String get ukuran => _str(['spk_ukuran', 'so_ukuran', 'Ukuran']);
  String get bahan => _str(['spk_kain', 'so_kain', 'Kain']);
  String get gramasi => _str(['spk_gramasi', 'so_gramasi', 'Gramasi']);
  String get finishing => _str(['spk_finishing', 'so_finishing', 'Finishing']);
  bool get sablon => _str(['spk_sablon', 'so_sablon']) == 'Y';
  bool get bordir => _str(['spk_bordir', 'so_bordir']) == 'Y';
  bool get sublim => _str(['spk_sublim', 'so_sublim']) == 'Y';

  double get harga => _numVal(['spk_harga', 'so_harga', 'Harga']).toDouble();
  double get hargaRiil => _numVal(['spk_hargariil', 'so_hargariil', 'HargaRiil']).toDouble();
  int get jumlah => _numVal(['spk_jumlah', 'so_jumlah', 'Pesan']).toInt();
  int get jumlahKirim => _numVal(['spk_jumlah_kirim', 'so_jumlah_kirim', 'Kirim']).toInt();

  String get nomorPo => _str(['spk_nomor_po', 'so_nomor_po', 'PO']);
  String get tglPo => _str(['spk_tgl_po', 'so_tgl_po', 'DatePO']);
  String get datelinePo => _str(['spk_datelinepo', 'so_datelinepo', 'DatelinePO']);
  String get ketPo => _str(['spk_ketpo', 'so_ketpo', 'KetPO']);
  bool get isAccCustomer => _str(['spk_acc_customer', 'so_acc_customer', 'AccCustomer']) == 'Y';
  String get accTanggal => _str(['spk_acc_tanggal', 'so_acc_tanggal', 'AccTanggal']);

  String get mapNomor => _str(['spk_memo', 'so_memo', 'MAP']);
  String get nomorMemo => _str(['spk_nomormemo', 'so_nomormemo', 'NomorMemo']);
  String get repeatNomor => _str(['spk_repeat', 'so_repeat', 'Repeat']);
  String get penNomor => _str(['spk_pen_nomor', 'so_pen_nomor', 'NoPenawaran']);
  String get penId => _str(['spk_pen_id', 'so_pen_id', 'PenawaranId', 'pen_id']);
  String get soLama => _str(['spk_lama', 'so_lama']);
  String get keterangan => _str(['spk_keterangan', 'so_keterangan', 'Keterangan']);

  bool get isClosed => _numVal(['spk_close', 'so_close', 'CloseStatus']) == 1;
  String get alasanClose => _str(['spk_close_alasan', 'so_close_alasan', 'AlasanClose']);
  bool get isCmoApproved => _str(['spk_cmo', 'so_cmo', 'CMO']).isNotEmpty;
  String get ngedit => _str(['Ngedit']);
  String get statusEdit => _str(['StatusEdit', 'statusEdit']);
  String get bahanPakai => _str(['spk_bahan', 'so_bahan'], 'Y');
  String get standarUkuran => _str(['spk_standar_ukuran', 'so_standar_ukuran'], 'KENCANA');
  String get varianUkuran => _str(['spk_varian_ukuran', 'so_varian_ukuran'], 'LENGAN_PENDEK');
  String get warnaBadan => _str(['spk_warna_badan', 'so_warna_badan']);
  String get warnaLengan => _str(['spk_warna_lengan', 'so_warna_lengan']);
  String get warnaLain => _str(['spk_warna_lain', 'so_warna_lain']);
  bool get hasSpkPpic => _numVal(['HasSpkPpic']) == 1 || _str(['SpkPpic']).isNotEmpty;
  String get spkPpic => _str(['SpkPpic']);
  bool get isSpkPpicClosed =>
      header['SpkPpicClose'] == true || _numVal(['SpkPpicClose']) == 1;
  String get userCreate => _str(['user_create']);
  bool get isLegacy => header['isLegacy'] == true;
  bool get isInvoiced => _numVal(['IsInvoiced']) == 1;
  bool get hasApprovedInvoice =>
      header['HasApprovedInvoice'] == true || _numVal(['HasApprovedInvoice']) == 1;
  bool get hasApprovedUbah =>
      header['HasApprovedUbah'] == true || _numVal(['HasApprovedUbah']) == 1;
  bool get isTutupBuku =>
      header['isTutupBuku'] == true || _numVal(['isTutupBuku']) == 1;
  int get urutPin => _numVal(['UrutPin']).toInt();
  String get nopoAcc => _str(['nopo_acc']);
  String get kepentinganAcc => _str(['kepentingan_acc']);
  String get aktif => _str(['spk_aktif', 'so_aktif'], 'Y');

  String get desain => _str(['spk_desain', 'so_desain']);
  bool get newDesign => _str(['spk_newdesign', 'so_newdesign']) == 'Y';
  String get tglAccProof => _str(['spk_tglaccproof', 'so_tglaccproof']);
  String get alokasiFlag => _str(['spk_alokasi', 'so_alokasi'], 'N');
  bool get mPotong => _str(['spk_mpotong', 'so_mpotong']) == 'Y';
  bool get mCetak => _str(['spk_mcetak', 'so_mcetak']) == 'Y';
  bool get mBordir => _str(['spk_mbordir', 'so_mbordir']) == 'Y';
  bool get mJahit => _str(['spk_mjahit', 'so_mjahit']) == 'Y';
  bool get mFinishing => _str(['spk_mfinishing', 'so_mfinishing']) == 'Y';
  String get invDc => _str(['spk_invdc', 'so_invdc']);
  int get jmlInvDc => _numVal(['jmlinvdc']).toInt();
  String get mapAccCustomer => _str(['map_acc_customer'], 'N');
  String get mapAccTanggal => _str(['map_acc_tanggal']);
  String get pdNomor => _str(['PdNomor']);
  String get pdPath => _str(['PdPath']);
  List<String> get lhkList {
    final raw = header['LhkList'];
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  int get totalSizeQty => sizes.fold(0, (sum, s) => sum + s.qty);
  int get divisiKode => int.tryParse(divisi) ?? 1;

  String mainImageUrl([String? base]) {
    final b = base ?? ApiConfig.imageBaseUrl;
    final direct = header['imageUrl']?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      if (direct.startsWith('http://') || direct.startsWith('https://')) return direct;
      return direct.startsWith('/') ? '$b$direct' : '$b/$direct';
    }
    final c = cab.isNotEmpty ? cab : 'HO-';
    return '$b/images/$c/$nomor.jpg';
  }

  String accImageUrl([String? base]) {
    final b = base ?? ApiConfig.imageBaseUrl;
    final direct = header['accImageUrl']?.toString().trim() ?? '';
    if (direct.isNotEmpty) {
      if (direct.startsWith('http://') || direct.startsWith('https://')) return direct;
      return direct.startsWith('/') ? '$b$direct' : '$b/$direct';
    }
    final c = cab.isNotEmpty ? cab : 'HO-';
    return '$b/images/$c/$nomor-acc.jpg';
  }

  factory SalesOrderDetailData.fromJson(Map<String, dynamic> json) {
    final rawHeader = json['header'] is Map
        ? Map<String, dynamic>.from(json['header'] as Map)
        : json;
    final sizesRaw = (json['dtlSize'] ?? json['sizes']) as List? ?? [];
    final kompRaw = (json['komponen'] ?? json['dtlKetKomponen']) as List? ?? [];
    final alokRaw = (json['alokasi'] ?? json['alokasiList']) as List? ?? [];
    final ketText = json['ketKomponen']?.toString() ?? '';

    return SalesOrderDetailData(
      header: rawHeader,
      sizes: SalesOrderSizeItem.deduplicate(
        sizesRaw
            .whereType<Map>()
            .map((s) => SalesOrderSizeItem.fromJson(Map<String, dynamic>.from(s))),
      ),
      komponen: kompRaw
          .whereType<Map>()
          .map((k) => SalesOrderKomponenItem.fromJson(Map<String, dynamic>.from(k)))
          .toList(),
      alokasi: alokRaw
          .whereType<Map>()
          .map((a) => SalesOrderAlokasiItem.fromJson(Map<String, dynamic>.from(a)))
          .toList(),
      ketKomponenText: ketText,
    );
  }
}
