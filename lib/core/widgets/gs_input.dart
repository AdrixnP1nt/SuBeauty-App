import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../utils/currency.dart';

/// Input numérico en Gs. con formato visual automático: 150000 → 150.000
class GsInput extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final bool autoFocus;

  const GsInput({super.key, required this.value, required this.onChanged, this.autoFocus = false});

  @override
  State<GsInput> createState() => _GsInputState();
}

class _GsInputState extends State<GsInput> {
  late final TextEditingController _ctrl;
  bool _internal = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value > 0 ? _fmt(widget.value) : '');
  }

  @override
  void didUpdateWidget(GsInput old) {
    super.didUpdateWidget(old);
    if (!_internal && old.value != widget.value) {
      final newText = widget.value > 0 ? _fmt(widget.value) : '';
      if (_ctrl.text != newText) {
        _ctrl.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    }
    _internal = false;
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  /// Formatea int a string con puntos: 150000 → "150.000"
  static String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _onChanged(String raw) {
    _internal = true;
    final digits = raw.replaceAll('.', '');
    final parsed = digits.isEmpty ? 0 : (int.tryParse(digits) ?? 0);
    // Re-format con puntos y mover cursor al final
    final formatted = parsed > 0 ? _fmt(parsed) : '';
    if (_ctrl.text != formatted) {
      _ctrl.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
    widget.onChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Text('Gs.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gold)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _ctrl,
              autofocus: widget.autoFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textDark),
              decoration: const InputDecoration(
                border: InputBorder.none,
                filled: false,
                hintText: '0',
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onChanged: _onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
