import 'package:flutter/material.dart';
import 'package:nour/nour_theme.dart';

class NourTextField extends StatelessWidget {
  const NourTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.suffix,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onFieldSubmitted: onSubmitted,
      style: const TextStyle(color: NourColors.white, fontSize: 15),
      cursorColor: NourColors.accent,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: NourColors.subtitle.withValues(alpha: 0.78),
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: NourColors.accent, size: 22),
        suffixIcon: suffix,
        filled: true,
        fillColor: NourColors.decorationFill.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            color: NourColors.decoration.withValues(alpha: 0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            color: NourColors.decoration.withValues(alpha: 0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: NourColors.accent, width: 1.5),
        ),
        errorStyle: const TextStyle(color: Color(0xFFFFC2C2), fontSize: 11),
      ),
    );
  }
}
