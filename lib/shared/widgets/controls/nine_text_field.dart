import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';

/// Legacy bridge pointing to official Design System [NineInput] from `D:\nine ui apps`
class NineTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final String? initialValue;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final int maxLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool readOnly;
  final VoidCallback? onTap;

  const NineTextField({
    super.key,
    this.label,
    this.hint,
    this.initialValue,
    this.controller,
    this.onChanged,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NineInput(
      label: label,
      placeholder: hint,
      initialValue: initialValue,
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      leadingIcon: prefixIcon,
      trailingIcon: suffixIcon,
      readOnly: readOnly,
      maxLines: maxLines,
      validator: validator,
      onTap: onTap,
    );
  }
}
