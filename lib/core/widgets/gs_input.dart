import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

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
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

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
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withAlpha(140)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          const Text(
            'Gs.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.goldSoft),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _ctrl,
              autofocus: widget.autoFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.ivory,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                filled: false,
                hintText: '0',
                hintStyle: TextStyle(color: AppColors.textMuted),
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
