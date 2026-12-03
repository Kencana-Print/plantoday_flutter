import 'package:flutter/material.dart';

class ReferencePickerField extends StatelessWidget {
  final String label;
  final String value;
  final String placeholder;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final bool isLocked;

  const ReferencePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    this.onTap,
    this.onClear,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value.trim().isNotEmpty;

    Widget suffix;
    if (isLocked) {
      suffix = const Icon(Icons.lock_outline, size: 18, color: Colors.grey);
    } else if (hasValue && onClear != null) {
      suffix = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Colors.red),
            tooltip: 'Hapus $label',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.search, size: 18),
          ),
        ],
      );
    } else {
      suffix = const Icon(Icons.search, size: 18);
    }

    return InkWell(
      onTap: isLocked ? null : onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: isLocked,
          fillColor: isLocked ? const Color(0xFFF1F5F9) : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          border: const OutlineInputBorder(),
          suffixIcon: suffix,
        ),
        child: Text(
          hasValue ? value : placeholder,
          style: TextStyle(
            fontSize: 13,
            color: hasValue
                ? (isLocked ? Colors.black54 : Colors.black87)
                : Colors.grey,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
