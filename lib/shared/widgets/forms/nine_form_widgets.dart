import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';

/// Header of a sub screen: 44px back button, title with subtitle, trailing slot.
class NineSubScreenHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final Widget? trailing;

  const NineSubScreenHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Row(
        children: [
          NineSquareIconButton(
            icon: TablerIcons.chevron_left,
            tooltip: 'Kembali',
            onPressed: onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tabularMedium.copyWith(letterSpacing: -0.2),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}

class NineSquareIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Dark fill for the main action of a header.
  final bool filled;

  const NineSquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: filled ? AppColors.ink : AppColors.surfaceMuted,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.squircleRadius,
            side: BorderSide(color: filled ? AppColors.ink : AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 44,
              child: Icon(
                icon,
                size: 18,
                color: filled ? AppColors.textInverse : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon, uppercase title and helper text above a hairline, used on form cards.
class NineCardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const NineCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15, color: AppColors.ink),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Small rounded label ("1 Terpilih", "Wajib Diisi", "3 / 5").
class NineTinyPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final TextStyle? style;

  const NineTinyPill(
    this.label, {
    super.key,
    this.background = AppColors.surfaceSubtle,
    this.foreground = AppColors.ink,
    this.style,
  });

  const NineTinyPill.green(this.label, {super.key, this.style})
      : background = AppColors.successBg,
        foreground = AppColors.limeText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: AppRadius.pillRadius),
      child: Text(
        label,
        style: (style ?? AppTextStyles.tabularXs).copyWith(color: foreground),
      ),
    );
  }
}

/// 11px bold label, with a red star when [required], and an optional error or
/// helper line under the control.
class NineFieldGroup extends StatelessWidget {
  final String label;
  final bool required;
  final Widget? trailing;
  final Widget child;
  final String? helper;
  final String? error;

  const NineFieldGroup({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.trailing,
    this.helper,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final note = error ?? helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: label,
                  children: [
                    if (required)
                      const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger)),
                  ],
                ),
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 6),
        child,
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(
            note,
            style: AppTextStyles.caption.copyWith(
              color: error != null ? AppColors.dangerText : AppColors.textSecondary,
              fontWeight: error != null ? FontWeight.w700 : null,
            ),
          ),
        ],
      ],
    );
  }
}

/// Text input of the prototype: 44px tall, slate fill, lime border on focus.
class NineFormField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String hint;
  final IconData? icon;
  final Color iconColor;
  final Widget? prefix;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final bool hasError;
  final TextStyle? style;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final String? semanticLabel;

  /// Masks the value and adds an eye button to reveal it.
  final bool isPassword;

  const NineFormField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hint,
    this.icon,
    this.iconColor = AppColors.ink,
    this.prefix,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLines = 1,
    this.hasError = false,
    this.style,
    this.textInputAction,
    this.onSubmitted,
    this.autofocus = false,
    this.semanticLabel,
    this.isPassword = false,
  });

  @override
  State<NineFormField> createState() => _NineFormFieldState();
}

class _NineFormFieldState extends State<NineFormField> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();
  late bool _obscured = widget.isPassword;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void didUpdateWidget(covariant NineFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow outside changes only; typing already updated the controller.
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final multiline = widget.maxLines > 1;
    final textStyle = widget.style ??
        AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w500, height: 1.4);
    return Semantics(
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: multiline ? 12 : 0),
          decoration: BoxDecoration(
            color: _focus.hasFocus ? AppColors.surface : AppColors.surfaceMuted,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: widget.hasError
                  ? AppColors.danger
                  : _focus.hasFocus
                      ? AppColors.primary
                      : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            crossAxisAlignment:
                multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              if (widget.prefix != null) ...[
                widget.prefix!,
                const SizedBox(width: 8),
              ] else if (widget.icon != null) ...[
                Padding(
                  padding: EdgeInsets.only(top: multiline ? 1 : 0),
                  child: Icon(widget.icon, size: 16, color: widget.iconColor),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  textCapitalization: widget.textCapitalization,
                  inputFormatters: widget.inputFormatters,
                  obscureText: _obscured,
                  minLines: widget.maxLines,
                  maxLines: widget.maxLines,
                  cursorColor: AppColors.primaryDark,
                  style: textStyle,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: multiline ? 0 : 12),
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              if (widget.isPassword)
                Tooltip(
                  message: _obscured ? 'Lihat password' : 'Sembunyikan password',
                  child: InkResponse(
                    onTap: () => setState(() => _obscured = !_obscured),
                    radius: 22,
                    child: Icon(
                      _obscured ? TablerIcons.eye : TablerIcons.eye_off,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Closed dropdown in the same shell as [NineFormField].
class NineSelectField extends StatelessWidget {
  final String? value;
  final String hint;
  final bool isOpen;
  final bool hasError;
  final VoidCallback onTap;

  const NineSelectField({
    super.key,
    required this.value,
    required this.hint,
    required this.onTap,
    this.isOpen = false,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = value;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.squircleRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: hasError
                  ? AppColors.danger
                  : isOpen
                      ? AppColors.primary
                      : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: text == null ? AppColors.textMuted : AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 150),
                child: const Icon(TablerIcons.chevron_down, size: 16, color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating option list shown under a [NineSelectField].
class NineOptionPanel extends StatelessWidget {
  final Widget? header;
  final List<({String label, bool selected, VoidCallback onTap})> options;
  final String? emptyText;

  const NineOptionPanel({super.key, this.header, required this.options, this.emptyText});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: const [
          BoxShadow(color: Color(0x24000000), blurRadius: 34, offset: Offset(0, 14)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?header,
          if (options.isEmpty && emptyText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Text(
                emptyText!,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 264),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final option in options)
                  InkWell(
                    onTap: option.onTap,
                    borderRadius: AppRadius.mdRadius,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.label,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight:
                                    option.selected ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (option.selected)
                            const Icon(TablerIcons.check, size: 14, color: AppColors.ink),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark (or slate) pill action, 48px tall as in the prototype.
class NinePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final Color? leadingColor;
  final IconData? trailing;
  final bool secondary;
  final bool isLoading;
  final double height;

  const NinePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.leadingColor,
    this.trailing,
    this.secondary = false,
    this.isLoading = false,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = secondary ? AppColors.ink : AppColors.textInverse;
    final enabled = onPressed != null && !isLoading;
    return Opacity(
      opacity: enabled || isLoading ? 1 : 0.45,
      child: Material(
        color: secondary ? AppColors.surfaceSubtle : AppColors.ink,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
                  )
                else ...[
                  if (leading != null) ...[
                    Icon(leading, size: 17, color: leadingColor ?? foreground),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: foreground,
                        fontWeight: secondary ? FontWeight.w700 : FontWeight.w800,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 7),
                    Icon(trailing, size: 15, color: foreground),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
