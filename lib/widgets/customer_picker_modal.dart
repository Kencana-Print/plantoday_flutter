import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/customer_model.dart';
import '../repositories/customer_repository.dart';
import '../repositories/lookup_repository.dart';

/// Fungsi pemanggil master modal pemilih customer.
/// Mengembalikan [CustomerModel] jika dipilih, atau `null` jika dibatalkan.
Future<CustomerModel?> showCustomerPickerModal(
  BuildContext context, {
  WidgetRef? ref,
  bool useErpLookup = false,
}) async {
  return showModalBottomSheet<CustomerModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CustomerPickerSheet(useErpLookup: useErpLookup),
  );
}

class _CustomerPickerSheet extends ConsumerStatefulWidget {
  final bool useErpLookup;
  const _CustomerPickerSheet({this.useErpLookup = false});

  @override
  ConsumerState<_CustomerPickerSheet> createState() =>
      _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends ConsumerState<_CustomerPickerSheet> {
  static const int _pageLimit = 20;
  final _searchController = TextEditingController();
  List<CustomerModel> _customers = [];
  bool _isLoading = false;
  int _page = 1;
  int _total = 0;
  bool _hasNext = false;
  Timer? _debounceTimer;
  bool _failed = false;
  int _fetchSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchCustomers(page: 1);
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
      _fetchCustomers(query: query, page: 1);
    });
  }

  Future<void> _fetchCustomers({String? query, int page = 1}) async {
    final seq = ++_fetchSeq;
    setState(() {
      _isLoading = true;
      _failed = false;
    });
    final q = query?.trim() ?? _searchController.text.trim();

    try {
      List<CustomerModel> results;
      int total;
      var current = page;
      var hasNext = false;
      if (widget.useErpLookup) {
        final res = await ref
            .read(lookupRepositoryProvider)
            .searchCustomerPaged(search: q, page: page, limit: _pageLimit);
        results = res.items;
        total = res.total;
        current = res.page;
        hasNext = res.hasNext;
      } else {
        final repo = ref.read(customerRepositoryProvider);
        results = q.isNotEmpty
            ? await repo.searchCustomer(q)
            : await repo.getRekapCalonCustomer();
        total = results.length;
        hasNext = (page * _pageLimit) < results.length;
      }
      if (!mounted || seq != _fetchSeq) return;
      setState(() {
        _customers = results;
        _page = current;
        _total = total;
        _hasNext = hasNext;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || seq != _fetchSeq) return;
      setState(() {
        _customers = [];
        _page = page;
        _total = 0;
        _hasNext = false;
        _failed = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final totalPages = _total > 0
        ? ((_total + _pageLimit - 1) ~/ _pageLimit)
        : 1;
    final safePage = widget.useErpLookup ? _page : _page.clamp(1, totalPages);
    final displayItems = widget.useErpLookup
        ? _customers
        : _customers
              .skip((safePage - 1) * _pageLimit)
              .take(_pageLimit)
              .toList();
    final canPrev = safePage > 1 && !_isLoading;
    final canNext =
        (widget.useErpLookup ? _hasNext : safePage < totalPages) && !_isLoading;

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
          // Drag handle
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

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pilih Customer',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.2,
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

          // Search Box
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color.fromRGBO(15, 23, 42, 0.06)),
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
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama customer...',
                      hintStyle: TextStyle(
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
                  valueListenable: _searchController,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _searchController.clear();
                        _fetchCustomers(query: '', page: 1);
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

          // Customer List
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.48,
            ),
            child: _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                  )
                : _failed
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Gagal memuat customer. Periksa koneksi Anda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => _fetchCustomers(page: _page),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  )
                : displayItems.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'Customer tidak ditemukan.',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF4F46E5)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add,
                            size: 16,
                            color: Color(0xFF4F46E5),
                          ),
                          label: const Text(
                            'Tambah Customer Baru',
                            style: TextStyle(
                              color: Color(0xFF4F46E5),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onPressed: () async {
                            Navigator.pop(context);
                            await context.push('/customer/tambah');
                          },
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: displayItems.length,
                    separatorBuilder: (ctx, i) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (ctx, i) {
                      final c = displayItems[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (c.korporasi == 'Y') ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF6366F1,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'PT',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${c.kota.isNotEmpty ? "${c.kota} • " : ""}${c.alamat}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Color(0xFF94A3B8),
                        ),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _total > 0
                    ? 'Total: $_total data'
                    : '${displayItems.length} data',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: canPrev
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFCBD5E1),
                    ),
                    onPressed: canPrev
                        ? () {
                            if (widget.useErpLookup) {
                              _fetchCustomers(page: safePage - 1);
                            } else {
                              setState(() => _page = safePage - 1);
                            }
                          }
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      totalPages > 1
                          ? 'Hal $safePage / $totalPages'
                          : 'Hal $safePage',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: canNext
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFCBD5E1),
                    ),
                    onPressed: canNext
                        ? () {
                            if (widget.useErpLookup) {
                              _fetchCustomers(page: safePage + 1);
                            } else {
                              setState(() => _page = safePage + 1);
                            }
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
