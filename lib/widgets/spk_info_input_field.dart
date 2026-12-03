import 'package:flutter/material.dart';
import 'form_flow_helper.dart';

class SpkInfoInputField extends StatefulWidget {
  final String labelText;
  final String value;
  final List<String> options;
  final bool isInvalid;
  final TextInputType? keyboardType;
  final ValueChanged<String> onChanged;

  const SpkInfoInputField({
    super.key,
    required this.labelText,
    required this.value,
    this.options = const [],
    this.isInvalid = false,
    this.keyboardType,
    required this.onChanged,
  });

  @override
  State<SpkInfoInputField> createState() => _SpkInfoInputFieldState();
}

class _SpkInfoInputFieldState extends State<SpkInfoInputField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant SpkInfoInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openFilterablePicker(List<String> cleanOptions) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _SpkInfoPickerSheet(
        title: widget.labelText,
        options: cleanOptions,
        initialValue: _controller.text,
      ),
    );
    if (selected != null && mounted) {
      _controller.text = selected;
      widget.onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanOptions = widget.options
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    return TextFormField(
      controller: _controller,
      keyboardType: widget.keyboardType,
      decoration: applyInvalidDecoration(
        InputDecoration(
          labelText: widget.labelText,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: const OutlineInputBorder(),
          suffixIcon: cleanOptions.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Pilih ${widget.labelText}',
                  icon: const Icon(Icons.arrow_drop_down),
                  onPressed: () => _openFilterablePicker(cleanOptions),
                ),
        ),
        widget.isInvalid,
      ),
      onChanged: widget.onChanged,
    );
  }
}

class _SpkInfoPickerSheet extends StatefulWidget {
  final String title;
  final List<String> options;
  final String initialValue;

  const _SpkInfoPickerSheet({
    required this.title,
    required this.options,
    required this.initialValue,
  });

  @override
  State<_SpkInfoPickerSheet> createState() => _SpkInfoPickerSheetState();
}

class _SpkInfoPickerSheetState extends State<_SpkInfoPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options
            .where((opt) => opt.toLowerCase().contains(q))
            .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 12,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pilih ${widget.title}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Cari / filter ${widget.title.toLowerCase()}...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (val) => setState(() => _query = val),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Tidak ada ${widget.title} yang cocok.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final opt = filtered[idx];
                          final isSelected =
                              opt.toLowerCase() ==
                              widget.initialValue.trim().toLowerCase();
                          return ListTile(
                            dense: true,
                            title: Text(
                              opt,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(Icons.check, size: 18)
                                : null,
                            onTap: () => Navigator.pop(context, opt),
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
}
