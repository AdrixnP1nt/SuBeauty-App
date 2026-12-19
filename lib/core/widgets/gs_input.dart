import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../utils/currency.dart';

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

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value > 0 ? widget.value.toString() : '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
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
          Text('Gs.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.gold)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _ctrl,
              autofocus: widget.autoFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textDark),
              decoration: const InputDecoration(border: InputBorder.none, filled: false, hintText: '0'),
              onChanged: (v) => widget.onChanged(parseGsInput(v)),
            ),
          ),
        ],
      ),
    );
  }
}
