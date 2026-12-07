import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/penawaran_picker_status.dart';
import '../repositories/lookup_repository.dart';

final _currencyFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

const int _defaultPageLimit = 20;

/// Modal Pemilih Permintaan Harga (Minta Harga)
Future<Map<String, dynamic>?> showMintaHargaPickerModal(
  BuildContext context, {
  String? custKode,
  String title = 'Pilih Permintaan Harga',
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MintaHargaPickerSheet(custKode: custKode, title: title),
  );
}

class _MintaHargaPickerSheet extends ConsumerStatefulWidget {
  final String? custKode;
  final String title;

  const _MintaHargaPickerSheet({this.custKode, required this.title});

  @override
  ConsumerState<_MintaHargaPickerSheet> createState() =>
      _MintaHargaPickerSheetState();
}

class _MintaHargaPickerSheetState extends ConsumerState<_MintaHargaPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetch(query: query, page: 1);
    });
  }

  Future<void> _fetch({String? query, required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchMintaHargaPaged(
      search: query ?? _searchController.text,
      custKode: widget.custKode,
      page: page,
      limit: _defaultPageLimit,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor MH atau nama pekerjaan...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada data Permintaan Harga yang cocok.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final nama = item['Nama']?.toString() ?? '-';
        final tgl = item['Tanggal']?.toString() ?? '';
        final divisi = item['Divisi']?.toString() ?? '';
        final sales = item['Sales']?.toString() ?? '';
        final qty = (item['QtyOrder'] as num?)?.toInt() ?? 0;
        final harga = (item['Harga'] as num?)?.toDouble() ?? 0.0;

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: divisi.isNotEmpty ? divisi : null,
          badgeColor: const Color(0xFFE0E7FF),
          badgeTextColor: const Color(0xFF3730A3),
          subtitle: nama,
          details: [
            if (tgl.isNotEmpty) 'Tgl: $tgl',
            'Qty: $qty',
            if (sales.isNotEmpty) 'Sales: $sales',
            if (harga > 0) _currencyFormat.format(harga),
          ],
        );
      },
    );
  }
}

/// Modal Pemilih MAP / Memo SPK
Future<Map<String, dynamic>?> showMapPickerModal(
  BuildContext context, {
  String? cusKode,
  String? perushKode,
  String? divisi,
  bool includeClosed = false,
  String title = 'Pilih Memo / MAP',
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MapPickerSheet(
      cusKode: cusKode,
      perushKode: perushKode,
      divisi: divisi,
      includeClosed: includeClosed,
      title: title,
    ),
  );
}

class _MapPickerSheet extends ConsumerStatefulWidget {
  final String? cusKode;
  final String? perushKode;
  final String? divisi;
  final bool includeClosed;
  final String title;

  const _MapPickerSheet({
    this.cusKode,
    this.perushKode,
    this.divisi,
    required this.includeClosed,
    required this.title,
  });

  @override
  ConsumerState<_MapPickerSheet> createState() => _MapPickerSheetState();
}

class _MapPickerSheetState extends ConsumerState<_MapPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _allItems = [];
  bool _isLoading = false;
  int _page = 1;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetch(query);
    });
  }

  Future<void> _fetch([String? query]) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final results = await repo.searchMapGarmen(
      search: query ?? _searchController.text,
      cusKode: widget.cusKode,
      perushKode: widget.perushKode,
      divisi: widget.divisi,
      includeClosed: widget.includeClosed,
    );

    if (mounted) {
      setState(() {
        _allItems = results;
        _page = 1;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _allItems.length;
    final totalPages = total > 0
        ? ((total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _defaultPageLimit;
    final pageItems = _allItems.skip(start).take(_defaultPageLimit).toList();

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor MAP atau nama produk...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      isLoading: _isLoading,
      isEmpty: pageItems.isEmpty,
      emptyMessage: 'Tidak ada data MAP yang cocok.',
      itemCount: pageItems.length,
      currentPage: safePage,
      totalPages: totalPages,
      totalItems: total,
      hasPrev: safePage > 1 && !_isLoading,
      hasNext: safePage < totalPages && !_isLoading,
      onPrevPage: () => setState(() => _page = safePage - 1),
      onNextPage: () => setState(() => _page = safePage + 1),
      itemBuilder: (context, index) {
        final item = pageItems[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final nama = item['Nama']?.toString() ?? '-';
        final tgl = item['Tanggal']?.toString() ?? '';
        final jumlah = (item['Jumlah'] as num?)?.toInt() ?? 0;
        final bahan = item['Bahan']?.toString() ?? '';
        final ukuran = item['Ukuran']?.toString() ?? '';
        final kurang = (item['Kurang'] as num?)?.toInt() ?? 0;
        final divisiNama = item['Divisi']?.toString().trim() ?? '';
        final divisiKode = item['DivisiKode']?.toString().trim() ?? '';
        final divisiLabel = divisiNama.isNotEmpty
            ? divisiNama
            : (divisiKode.isNotEmpty ? 'Div $divisiKode' : '');

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          secondaryBadgeText: divisiLabel.isNotEmpty ? divisiLabel : null,
          secondaryBadgeColor: const Color(0xFFEEF2FF),
          secondaryBadgeTextColor: const Color(0xFF3730A3),
          badgeText: tgl.isNotEmpty ? tgl : null,
          badgeColor: const Color(0xFFF1F5F9),
          badgeTextColor: const Color(0xFF475569),
          subtitle: nama,
          details: [
            'Jml: $jumlah',
            if (bahan.isNotEmpty) 'Bahan: $bahan',
            if (ukuran.isNotEmpty) 'Uk: $ukuran',
            if (kurang > 0) 'Sisa Kirim: $kurang',
          ],
        );
      },
    );
  }
}

/// Modal Pemilih SJ Memo
Future<Map<String, dynamic>?> showSjMemoPickerModal(
  BuildContext context, {
  String title = 'Pilih No. SJ Memo',
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SjMemoPickerSheet(title: title),
  );
}

class _SjMemoPickerSheet extends ConsumerStatefulWidget {
  final String title;
  const _SjMemoPickerSheet({required this.title});

  @override
  ConsumerState<_SjMemoPickerSheet> createState() => _SjMemoPickerSheetState();
}

class _SjMemoPickerSheetState extends ConsumerState<_SjMemoPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetch(query: query, page: 1);
    });
  }

  Future<void> _fetch({String? query, required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchSjMemoPaged(
      search: query ?? _searchController.text,
      page: page,
      limit: _defaultPageLimit,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor SJ Memo atau nama customer...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada data SJ Memo yang cocok.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final tgl = item['Tanggal']?.toString() ?? '';
        final customer = item['Customer']?.toString() ?? '-';
        final kdCus = item['KdCus']?.toString() ?? '';

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: tgl.isNotEmpty ? tgl : null,
          badgeColor: const Color(0xFFE0F2FE),
          badgeTextColor: const Color(0xFF0369A1),
          subtitle: customer,
          details: [
            if (kdCus.isNotEmpty) 'Kd Cus: $kdCus',
          ],
        );
      },
    );
  }
}

/// Modal Pemilih SPK / SO
Future<Map<String, dynamic>?> showSpkPickerModal(
  BuildContext context, {
  String? cusKode,
  String? perushKode,
  String? divisi,
  String filterMode = 'all',
  String title = 'Pilih SPK / Sales Order',
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SpkPickerSheet(
      cusKode: cusKode,
      perushKode: perushKode,
      divisi: divisi,
      filterMode: filterMode,
      title: title,
    ),
  );
}

class _SpkPickerSheet extends ConsumerStatefulWidget {
  final String? cusKode;
  final String? perushKode;
  final String? divisi;
  final String filterMode;
  final String title;

  const _SpkPickerSheet({
    this.cusKode,
    this.perushKode,
    this.divisi,
    required this.filterMode,
    required this.title,
  });

  @override
  ConsumerState<_SpkPickerSheet> createState() => _SpkPickerSheetState();
}

class _SpkPickerSheetState extends ConsumerState<_SpkPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetch(query: query, page: 1);
    });
  }

  Future<void> _fetch({String? query, required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchSpkPaged(
      search: query ?? _searchController.text,
      page: page,
      limit: _defaultPageLimit,
      filterMode: widget.filterMode,
      cusKode: widget.cusKode,
      perushKode: widget.perushKode,
      divisi: widget.divisi,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor SPK/SO atau nama pekerjaan...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada data SPK / SO yang cocok.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final nama = item['Nama']?.toString() ?? '-';
        final tgl = item['Tanggal']?.toString() ?? '';
        final jumlah = (item['Jumlah'] as num?)?.toInt() ?? 0;
        final kain = item['Kain']?.toString() ?? '';
        final ukuran = item['Ukuran']?.toString() ?? '';
        final finishing = item['Finishing']?.toString() ?? '';

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: tgl.isNotEmpty ? tgl : null,
          badgeColor: const Color(0xFFFEF3C7),
          badgeTextColor: const Color(0xFF92400E),
          subtitle: nama,
          details: [
            'Qty: $jumlah',
            if (kain.isNotEmpty) 'Kain: $kain',
            if (ukuran.isNotEmpty) 'Uk: $ukuran',
            if (finishing.isNotEmpty) 'Fin: $finishing',
          ],
        );
      },
    );
  }
}

/// Modal Pemilih Surat Penawaran (Header + Detail Item Barang)
Future<Map<String, dynamic>?> showPenawaranPickerModal(
  BuildContext context, {
  String? custKode,
  String title = 'Pilih Surat Penawaran',
}) async {
  final header = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PenawaranPickerSheet(custKode: custKode, title: title),
  );

  if (header == null || !context.mounted) return null;

  final penNomor = header['pen_nomor']?.toString().trim() ?? '';
  if (penNomor.isEmpty) return null;

  final selectedItem = await showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PenawaranItemPickerSheet(penNomor: penNomor),
  );

  if (selectedItem == null || !context.mounted) return null;

  return {
    ...header,
    ...selectedItem,
  };
}

class _PenawaranPickerSheet extends ConsumerStatefulWidget {
  final String? custKode;
  final String title;

  const _PenawaranPickerSheet({this.custKode, required this.title});

  @override
  ConsumerState<_PenawaranPickerSheet> createState() =>
      _PenawaranPickerSheetState();
}

class _PenawaranPickerSheetState extends ConsumerState<_PenawaranPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _fetch(query: query, page: 1);
    });
  }

  Future<void> _fetch({String? query, required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchPenawaranPaged(
      search: query ?? _searchController.text,
      custKode: widget.custKode,
      page: page,
      limit: _defaultPageLimit,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor penawaran atau customer...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada surat penawaran yang cocok.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['pen_nomor']?.toString() ?? '-';
        final tgl = item['pen_tanggal']?.toString() ?? '';
        final cusNama = item['cus_nama']?.toString() ?? '';
        final status = resolvePenawaranPickerStatus(item);

        Color? statusBadgeBg;
        switch (status.tone) {
          case PenawaranPickerTone.warning:
            statusBadgeBg = const Color(0xFFFEF3C7);
            break;
          case PenawaranPickerTone.danger:
            statusBadgeBg = const Color(0xFFFEE2E2);
            break;
          case PenawaranPickerTone.info:
            statusBadgeBg = const Color(0xFFE0F2FE);
            break;
          case PenawaranPickerTone.neutral:
            statusBadgeBg = const Color(0xFFF1F5F9);
            break;
        }
        final statusBadgeFg = switch (status.tone) {
          PenawaranPickerTone.warning => const Color(0xFFB45309),
          PenawaranPickerTone.danger => const Color(0xFFB91C1C),
          PenawaranPickerTone.info => const Color(0xFF0369A1),
          PenawaranPickerTone.neutral => const Color(0xFF475569),
        };

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          disabled: false,
          title: nomor,
          secondaryBadgeText: status.badge,
          secondaryBadgeColor: statusBadgeBg,
          secondaryBadgeTextColor: statusBadgeFg,
          badgeText: tgl.isNotEmpty ? tgl : null,
          badgeColor: const Color(0xFFE0E7FF),
          badgeTextColor: const Color(0xFF3730A3),
          subtitle: cusNama.isNotEmpty ? cusNama : 'Customer Tidak Diketahui',
          details: [status.hint],
        );
      },
    );
  }
}

class _PenawaranItemPickerSheet extends ConsumerStatefulWidget {
  final String penNomor;

  const _PenawaranItemPickerSheet({required this.penNomor});

  @override
  ConsumerState<_PenawaranItemPickerSheet> createState() =>
      _PenawaranItemPickerSheetState();
}

class _PenawaranItemPickerSheetState
    extends ConsumerState<_PenawaranItemPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final details = await repo.getPenawaranDetail(widget.penNomor);
    if (mounted) {
      setState(() {
        _items = details;
        _page = 1;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _items.where((d) {
      if (q.isEmpty) return true;
      final id = (d['id']?.toString() ?? '').toLowerCase();
      final nama = (d['Nama']?.toString() ?? '').toLowerCase();
      final bahan = (d['Bahan']?.toString() ?? '').toLowerCase();
      final ukuran = (d['Ukuran']?.toString() ?? '').toLowerCase();
      return id.contains(q) ||
          nama.contains(q) ||
          bahan.contains(q) ||
          ukuran.contains(q);
    }).toList();

    final total = filtered.length;
    final totalPages = total > 0
        ? ((total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _defaultPageLimit;
    final pageItems = filtered.skip(start).take(_defaultPageLimit).toList();

    return _BaseLookupSheet(
      title: 'Pilih Detail Penawaran (${widget.penNomor})',
      searchHint: 'Cari nama barang atau bahan...',
      searchController: _searchController,
      onSearchChanged: (_) => setState(() => _page = 1),
      isLoading: _isLoading,
      isEmpty: pageItems.isEmpty,
      emptyMessage: _items.isEmpty
          ? 'Tidak ada data detail untuk penawaran ini.'
          : 'Tidak ada item penawaran yang cocok.',
      itemCount: pageItems.length,
      currentPage: safePage,
      totalPages: totalPages,
      totalItems: total,
      hasPrev: safePage > 1 && !_isLoading,
      hasNext: safePage < totalPages && !_isLoading,
      onPrevPage: () => setState(() => _page = safePage - 1),
      onNextPage: () => setState(() => _page = safePage + 1),
      itemBuilder: (context, index) {
        final d = pageItems[index];
        final id = d['id']?.toString() ?? '';
        final status = d['Status']?.toString().toUpperCase() ?? '';
        final nama = d['Nama']?.toString() ?? '-';
        final bahan = d['Bahan']?.toString() ?? '';
        final ukuran = d['Ukuran']?.toString() ?? '';
        final satuan = d['Satuan']?.toString() ?? '';
        final qty = (d['Qty'] as num?)?.toInt() ?? 0;
        final harga = (d['Harga'] as num?)?.toDouble() ?? 0.0;
        final totalHarga = (d['Total'] as num?)?.toDouble() ?? 0.0;
        // Semua item bisa dipilih — validasi MAP/SPK dijalankan backend saat simpan.

        return _LookupCard(
          onTap: () => Navigator.pop(context, d),
          disabled: false,
          title: nama,
          secondaryBadgeText: status == 'CLOSE' || status == 'BATAL'
              ? status
              : null,
          secondaryBadgeColor: const Color(0xFFFEF3C7),
          secondaryBadgeTextColor: const Color(0xFFB45309),
          badgeText: id.isNotEmpty ? 'ID: $id' : null,
          badgeColor: const Color(0xFFE0E7FF),
          badgeTextColor: const Color(0xFF475569),
          subtitle: bahan.isNotEmpty ? 'Bahan: $bahan' : '',
          details: [
            'Qty: $qty${satuan.isNotEmpty ? ' $satuan' : ''}',
            if (ukuran.isNotEmpty) 'Uk: $ukuran',
            if (harga > 0) 'Harga: ${_currencyFormat.format(harga)}',
            if (totalHarga > 0) 'Total: ${_currencyFormat.format(totalHarga)}',
          ],
        );
      },
    );
  }
}

/// Modal Pemilih Riwayat Alamat Pengiriman
Future<Map<String, dynamic>?> showHistoryAlokasiPickerModal(
  BuildContext context, {
  required String cusKode,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _HistoryAlokasiPickerSheet(cusKode: cusKode),
  );
}

class _HistoryAlokasiPickerSheet extends ConsumerStatefulWidget {
  final String cusKode;

  const _HistoryAlokasiPickerSheet({required this.cusKode});

  @override
  ConsumerState<_HistoryAlokasiPickerSheet> createState() =>
      _HistoryAlokasiPickerSheetState();
}

class _HistoryAlokasiPickerSheetState
    extends ConsumerState<_HistoryAlokasiPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch({required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.getHistoryAlokasiPaged(
      cusKode: widget.cusKode,
      page: page,
      limit: _defaultPageLimit,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _items.where((item) {
      if (q.isEmpty) return true;
      final t = (item['Toko']?.toString() ?? '').toLowerCase();
      final a = (item['Alamat']?.toString() ?? '').toLowerCase();
      final k = (item['Kota']?.toString() ?? '').toLowerCase();
      return t.contains(q) || a.contains(q) || k.contains(q);
    }).toList();

    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: 'Riwayat Alamat Pengiriman',
      searchHint: 'Cari nama toko, alamat, atau kota...',
      searchController: _searchController,
      onSearchChanged: (_) => setState(() {}),
      isLoading: _isLoading,
      isEmpty: filtered.isEmpty,
      emptyMessage: 'Tidak ada riwayat alamat untuk customer ini.',
      itemCount: filtered.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final a = filtered[index];
        final toko = a['Toko']?.toString().trim() ?? '';
        final alamat = a['Alamat']?.toString().trim() ?? '-';
        final kota = a['Kota']?.toString().trim() ?? '';

        return _LookupCard(
          onTap: () => Navigator.pop(context, a),
          title: toko.isNotEmpty ? toko : (kota.isNotEmpty ? kota : alamat),
          badgeText: kota.isNotEmpty && toko.isNotEmpty ? kota : null,
          badgeColor: const Color(0xFFDCFCE7),
          badgeTextColor: const Color(0xFF166534),
          subtitle: alamat,
          details: const ['Gunakan alamat ini untuk tujuan pengiriman'],
        );
      },
    );
  }
}

/// Modal Pemilih Salesman (filter sesuai user login di backend)
Future<Map<String, String>?> showSalesPickerModal(BuildContext context) {
  return showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _SalesPickerSheet(),
  );
}

class _SalesPickerSheet extends ConsumerStatefulWidget {
  const _SalesPickerSheet();

  @override
  ConsumerState<_SalesPickerSheet> createState() => _SalesPickerSheetState();
}

class _SalesPickerSheetState extends ConsumerState<_SalesPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, String>> _allItems = [];
  bool _isLoading = false;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final results = await repo.getSales();
    if (mounted) {
      setState(() {
        _allItems = results;
        _page = 1;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _allItems.where((s) {
      if (q.isEmpty) return true;
      return (s['kode'] ?? '').toLowerCase().contains(q) ||
          (s['nama'] ?? '').toLowerCase().contains(q);
    }).toList();

    final total = filtered.length;
    final totalPages = total > 0
        ? ((total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _defaultPageLimit;
    final pageItems = filtered.skip(start).take(_defaultPageLimit).toList();

    return _BaseLookupSheet(
      title: 'Pilih Salesman',
      searchHint: 'Cari kode atau nama sales...',
      searchController: _searchController,
      onSearchChanged: (_) => setState(() => _page = 1),
      isLoading: _isLoading,
      isEmpty: pageItems.isEmpty,
      emptyMessage: 'Tidak ada data sales yang sesuai.',
      itemCount: pageItems.length,
      currentPage: safePage,
      totalPages: totalPages,
      totalItems: total,
      hasPrev: safePage > 1 && !_isLoading,
      hasNext: safePage < totalPages && !_isLoading,
      onPrevPage: () => setState(() => _page = safePage - 1),
      onNextPage: () => setState(() => _page = safePage + 1),
      itemBuilder: (context, index) {
        final s = pageItems[index];
        return _LookupCard(
          onTap: () => Navigator.pop(context, s),
          title: '${s['kode']} - ${s['nama']}',
          subtitle: s['alamat'] ?? '',
        );
      },
    );
  }
}

/// Modal Pemilih Perusahaan
Future<Map<String, String>?> showPerusahaanPickerModal(BuildContext context) {
  return showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _PerusahaanPickerSheet(),
  );
}

class _PerusahaanPickerSheet extends ConsumerStatefulWidget {
  const _PerusahaanPickerSheet();

  @override
  ConsumerState<_PerusahaanPickerSheet> createState() =>
      _PerusahaanPickerSheetState();
}

class _PerusahaanPickerSheetState
    extends ConsumerState<_PerusahaanPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, String>> _allItems = [];
  bool _isLoading = false;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final results = await repo.getPerusahaan();
    if (mounted) {
      setState(() {
        _allItems = results;
        _page = 1;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchController.text.trim().toLowerCase();
    final filtered = _allItems.where((p) {
      if (q.isEmpty) return true;
      return (p['kode'] ?? '').toLowerCase().contains(q) ||
          (p['nama'] ?? '').toLowerCase().contains(q);
    }).toList();

    final total = filtered.length;
    final totalPages = total > 0
        ? ((total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;
    final safePage = _page.clamp(1, totalPages);
    final start = (safePage - 1) * _defaultPageLimit;
    final pageItems = filtered.skip(start).take(_defaultPageLimit).toList();

    return _BaseLookupSheet(
      title: 'Pilih Perusahaan',
      searchHint: 'Cari kode atau nama perusahaan...',
      searchController: _searchController,
      onSearchChanged: (_) => setState(() => _page = 1),
      isLoading: _isLoading,
      isEmpty: pageItems.isEmpty,
      emptyMessage: 'Tidak ada data perusahaan.',
      itemCount: pageItems.length,
      currentPage: safePage,
      totalPages: totalPages,
      totalItems: total,
      hasPrev: safePage > 1 && !_isLoading,
      hasNext: safePage < totalPages && !_isLoading,
      onPrevPage: () => setState(() => _page = safePage - 1),
      onNextPage: () => setState(() => _page = safePage + 1),
      itemBuilder: (context, index) {
        final p = pageItems[index];
        return _LookupCard(
          onTap: () => Navigator.pop(context, p),
          title: '${p['kode']} - ${p['nama']}',
          subtitle: p['alamat'] ?? '',
        );
      },
    );
  }
}

/// Modal Pemilih Invoice Gudang DC (untuk Ambil Stok DC di SO)
Future<Map<String, dynamic>?> showInvDcPickerModal(BuildContext context) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _InvDcPickerSheet(),
  );
}

class _InvDcPickerSheet extends ConsumerStatefulWidget {
  const _InvDcPickerSheet();

  @override
  ConsumerState<_InvDcPickerSheet> createState() => _InvDcPickerSheetState();
}

class _InvDcPickerSheetState extends ConsumerState<_InvDcPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch({required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchInvDcPaged(
      search: _searchController.text,
      page: page,
      limit: _defaultPageLimit,
    );
    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : null;
    return _BaseLookupSheet(
      title: 'Pilih Invoice Gudang DC',
      searchHint: 'Cari nomor invoice atau keterangan...',
      searchController: _searchController,
      onSearchChanged: (_) => _fetch(page: 1),
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada data Invoice Gudang DC.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total > 0 ? _total : null,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final tanggal = item['Tanggal']?.toString() ?? '';
        final qty = (item['Qty'] as num?)?.toInt() ?? 0;
        final ket = item['Keterangan']?.toString() ?? '';
        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: qty > 0 ? 'Qty: $qty' : null,
          badgeColor: const Color(0xFFE0F2FE),
          badgeTextColor: const Color(0xFF0369A1),
          subtitle: ket.isNotEmpty ? ket : 'Invoice Gudang DC',
          details: [if (tanggal.isNotEmpty) 'Tgl: $tanggal'],
        );
      },
    );
  }
}

/// Modal Pemilih SO Kaosan / Bordir (Divisi 3)
Future<Map<String, dynamic>?> showSoKaosanPickerModal(
  BuildContext context, {
  String? joKode,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SoKaosanPickerSheet(joKode: joKode),
  );
}

class _SoKaosanPickerSheet extends ConsumerStatefulWidget {
  final String? joKode;

  const _SoKaosanPickerSheet({this.joKode});

  @override
  ConsumerState<_SoKaosanPickerSheet> createState() =>
      _SoKaosanPickerSheetState();
}

class _SoKaosanPickerSheetState extends ConsumerState<_SoKaosanPickerSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch({required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchSoKaosanPaged(
      search: _searchController.text,
      joKode: widget.joKode,
      page: page,
      limit: _defaultPageLimit,
    );
    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : null;
    return _BaseLookupSheet(
      title: 'Pilih No. SO DTF / SO Kaosan',
      searchHint: 'Cari nomor SO atau nama customer...',
      searchController: _searchController,
      onSearchChanged: (_) => _fetch(page: 1),
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: 'Tidak ada data SO Kaosan.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total > 0 ? _total : null,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final tanggal = item['Tanggal']?.toString() ?? '';
        final customer = item['Customer']?.toString() ?? '-';
        final alamat = item['Alamat']?.toString() ?? '';
        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: tanggal.isNotEmpty ? tanggal : null,
          badgeColor: const Color(0xFFF1F5F9),
          badgeTextColor: const Color(0xFF475569),
          subtitle: customer,
          details: [if (alamat.isNotEmpty) alamat],
        );
      },
    );
  }
}

// ── REUSABLE BASE SHEET COMPONENT ──
/// Modal Pemilih Setoran Pembayaran (DP Customer: BG/CS/BT/PT)
Future<Map<String, dynamic>?> showSetoranPembayaranPickerModal(
  BuildContext context, {
  required String custKode,
  String title = 'Pilih Setoran Pembayaran',
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SetoranPembayaranPickerSheet(
      custKode: custKode,
      title: title,
    ),
  );
}

class _SetoranPembayaranPickerSheet extends ConsumerStatefulWidget {
  final String custKode;
  final String title;

  const _SetoranPembayaranPickerSheet({
    required this.custKode,
    required this.title,
  });

  @override
  ConsumerState<_SetoranPembayaranPickerSheet> createState() =>
      _SetoranPembayaranPickerSheetState();
}

class _SetoranPembayaranPickerSheetState
    extends ConsumerState<_SetoranPembayaranPickerSheet> {
  static const List<({String label, String value})> _tabs = [
    (label: 'Semua', value: 'ALL'),
    (label: 'Giro (BG)', value: 'BG'),
    (label: 'Cash (CS)', value: 'CS'),
    (label: 'Transfer (BT)', value: 'BT'),
    (label: 'Potongan (PT)', value: 'PT'),
  ];

  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = false;
  String _activeTipe = 'ALL';
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _fetch(query: query, page: 1);
    });
  }

  Future<void> _fetch({String? query, required int page}) async {
    setState(() => _isLoading = true);
    final repo = ref.read(lookupRepositoryProvider);
    final res = await repo.searchSetoranPembayaranPaged(
      custKode: widget.custKode,
      tipe: _activeTipe,
      search: query ?? _searchController.text,
      page: page,
      limit: _defaultPageLimit,
    );

    if (mounted) {
      setState(() {
        _items = res.items;
        _page = res.page;
        _total = res.total;
        _hasNext = res.hasNext;
        _isLoading = false;
      });
    }
  }

  String _formatDate(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty) return '-';
    final parsed = DateTime.tryParse(s);
    if (parsed == null) return s;
    final d = parsed.isUtc ? parsed.toLocal() : parsed;
    return DateFormat('dd-MM-yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _total > 0
        ? ((_total + _defaultPageLimit - 1) ~/ _defaultPageLimit)
        : 1;

    return _BaseLookupSheet(
      title: widget.title,
      searchHint: 'Cari nomor atau keterangan...',
      searchController: _searchController,
      onSearchChanged: _onSearchChanged,
      filterBar: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _tabs.map((t) {
            final selected = _activeTipe == t.value;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  t.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF334155),
                  ),
                ),
                selected: selected,
                selectedColor: AppColors.primary,
                backgroundColor: const Color(0xFFF1F5F9),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                onSelected: (_) {
                  if (_activeTipe == t.value) return;
                  setState(() => _activeTipe = t.value);
                  _fetch(page: 1);
                },
              ),
            );
          }).toList(),
        ),
      ),
      isLoading: _isLoading,
      isEmpty: _items.isEmpty,
      emptyMessage: _searchController.text.trim().isNotEmpty
          ? 'Tidak ada hasil untuk "${_searchController.text.trim()}"'
          : 'Tidak ada data setoran pembayaran.',
      itemCount: _items.length,
      currentPage: _page,
      totalPages: totalPages,
      totalItems: _total,
      hasPrev: _page > 1 && !_isLoading,
      hasNext: _hasNext && !_isLoading,
      onPrevPage: () => _fetch(page: _page - 1),
      onNextPage: () => _fetch(page: _page + 1),
      itemBuilder: (context, index) {
        final item = _items[index];
        final nomor = item['Nomor']?.toString() ?? '-';
        final kodeBayar = item['KodeBayar']?.toString() ?? '';
        final tgl = _formatDate(item['Tanggal']);
        final nominal = num.tryParse(item['Nominal']?.toString() ?? '') ?? 0;
        final notes = item['Notes']?.toString().trim() ?? '';

        return _LookupCard(
          onTap: () => Navigator.pop(context, item),
          title: nomor,
          badgeText: kodeBayar.isNotEmpty ? kodeBayar : null,
          badgeColor: const Color(0xFFE0E7FF),
          badgeTextColor: const Color(0xFF3730A3),
          subtitle: '${_currencyFormat.format(nominal)}  •  $tgl',
          details: notes.isNotEmpty ? [notes] : const [],
        );
      },
    );
  }
}

class _BaseLookupSheet extends StatelessWidget {
  final String title;
  final String searchHint;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final bool isLoading;
  final bool isEmpty;
  final String emptyMessage;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int? currentPage;
  final int? totalPages;
  final int? totalItems;
  final bool hasPrev;
  final bool hasNext;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;
  final Widget? filterBar;

  const _BaseLookupSheet({
    required this.title,
    required this.searchHint,
    required this.searchController,
    required this.onSearchChanged,
    required this.isLoading,
    required this.isEmpty,
    required this.emptyMessage,
    required this.itemCount,
    required this.itemBuilder,
    this.currentPage,
    this.totalPages,
    this.totalItems,
    this.hasPrev = false,
    this.hasNext = false,
    this.onPrevPage,
    this.onNextPage,
    this.filterBar,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(height: 12, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 4),
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color.fromRGBO(15, 23, 42, 0.06),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: searchHint,
                      hintStyle: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      filled: false,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: searchController,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (filterBar != null) ...[
            filterBar!,
            const SizedBox(height: 10),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.48,
            ),
            child: isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                : isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              emptyMessage,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: itemCount,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: itemBuilder,
                      ),
          ),
          if (currentPage != null) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  (totalItems ?? 0) > 0
                      ? 'Total: $totalItems data'
                      : (itemCount > 0 ? '$itemCount data' : '0 data'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PaginationButton(
                      icon: Icons.chevron_left_rounded,
                      onPressed: hasPrev ? onPrevPage : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        (totalPages ?? 1) > 1
                            ? 'Hal $currentPage / $totalPages'
                            : 'Hal $currentPage',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    _PaginationButton(
                      icon: Icons.chevron_right_rounded,
                      onPressed: hasNext ? onNextPage : null,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PaginationButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _PaginationButton({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF1F5F9) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
        ),
      ),
    );
  }
}

class _LookupCard extends StatelessWidget {
  final VoidCallback? onTap;
  final bool disabled;
  final String title;
  final String? subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final String? secondaryBadgeText;
  final Color? secondaryBadgeColor;
  final Color? secondaryBadgeTextColor;
  final List<String> details;

  const _LookupCard({
    required this.onTap,
    this.disabled = false,
    required this.title,
    this.subtitle,
    this.badgeText,
    this.badgeColor,
    this.badgeTextColor,
    this.secondaryBadgeText,
    this.secondaryBadgeColor,
    this.secondaryBadgeTextColor,
    this.details = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.62 : 1.0,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: disabled ? const Color(0xFFF8FAFC) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                if (secondaryBadgeText != null &&
                    secondaryBadgeText!.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: secondaryBadgeColor ?? const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: (secondaryBadgeTextColor ??
                                const Color(0xFF3730A3))
                            .withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      secondaryBadgeText!,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color:
                            secondaryBadgeTextColor ?? const Color(0xFF3730A3),
                      ),
                    ),
                  ),
                  if (badgeText != null && badgeText!.isNotEmpty)
                    const SizedBox(width: 6),
                ],
                if (badgeText != null && badgeText!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeColor ?? const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeTextColor ?? const Color(0xFF475569),
                      ),
                    ),
                  ),
              ],
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF334155),
                ),
              ),
            ],
            if (details.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: details.map((d) {
                  return Text(
                    d,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
