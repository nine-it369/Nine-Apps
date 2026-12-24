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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          NineSquareIconButton(
            icon: TablerIcons.chevron_left,
            tooltip: 'Kembali',
            onPressed: onBack,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3,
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
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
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
          color: filled ? AppColors.ink : AppColors.surface,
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

/// Numbered obsidian badge (or monochrome icon), title and helper text above a
/// hairline, matching `D:\Garage Website\Frontend\app\components\booking`.
class NineCardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// Optional 2-digit step badge (e.g. `'01'`, `'02'`) styled in solid Obsidian.
  final String? stepNumber;

  const NineCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.stepNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(9),
            ),
            child: stepNumber != null
                ? Text(
                    stepNumber!,
                    style: AppTextStyles.tabularSmall.copyWith(
                      color: AppColors.textInverse,
                    ),
                  )
                : Icon(icon, size: 16, color: AppColors.textInverse),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: AppRadius.pillRadius),
      child: Text(
        label,
        style: (style ?? AppTextStyles.tabularXs).copyWith(color: foreground),
      ),
    );
  }
}

/// Label with a red star when [required], and an optional error or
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
                style: AppTextStyles.labelMedium,
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 8),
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

/// The one look of every field: white, round, with a lime ring while [active].
BoxDecoration nineFieldDecoration({bool active = false, bool hasError = false}) => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.fieldRadius,
      border: Border.all(
        color: hasError
            ? AppColors.danger
            : active
                ? AppColors.primary
                : AppColors.border,
      ),
      boxShadow: [
        if (active)
          BoxShadow(
            color: (hasError ? AppColors.danger : AppColors.primary).withValues(alpha: 0.16),
            spreadRadius: 3,
          ),
      ],
    );

/// Text input, 48px tall, in the [nineFieldDecoration] shell.
/// Give it a [value], or a [controller] that the caller owns.
class NineFormField extends StatefulWidget {
  final String value;
  final TextEditingController? controller;
  final ValueChanged<String> onChanged;
  final String hint;
  final IconData? icon;
  final Color iconColor;
  final Widget? prefix;

  /// Action at the end of the field, 48px wide.
  final Widget? suffix;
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

  final Iterable<String>? autofillHints;

  /// Masks the value, keeps it out of keyboard suggestions, and adds an eye button.
  final bool isPassword;

  const NineFormField({
    super.key,
    this.value = '',
    this.controller,
    required this.onChanged,
    required this.hint,
    this.icon,
    this.iconColor = AppColors.ink,
    this.prefix,
    this.suffix,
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
    this.autofillHints,
    this.isPassword = false,
  });

  @override
  State<NineFormField> createState() => _NineFormFieldState();
}

class _NineFormFieldState extends State<NineFormField> {
  late final _controller = widget.controller ?? TextEditingController(text: widget.value);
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
    if (widget.controller == null &&
        widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChanged)
      ..dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final multiline = widget.maxLines > 1;
    final textStyle =
        widget.style ?? AppTextStyles.bodyMedium.copyWith(color: AppColors.ink);
    return Semantics(
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true, // The text field itself is announced.
        onTap: _focus.requestFocus,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.fromLTRB(
            16,
            multiline ? 12 : 0,
            widget.isPassword || widget.suffix != null ? 0 : 16,
            multiline ? 12 : 0,
          ),
          decoration: nineFieldDecoration(active: _focus.hasFocus, hasError: widget.hasError),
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
                const SizedBox(width: 12),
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
                  autocorrect: !widget.isPassword,
                  enableSuggestions: !widget.isPassword,
                  autofillHints: widget.autofillHints,
                  minLines: widget.maxLines,
                  maxLines: widget.maxLines,
                  cursorColor: AppColors.primaryDark,
                  style: textStyle,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: multiline ? 0 : 12),
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ),
              if (widget.isPassword)
                Tooltip(
                  message: _obscured ? 'Lihat password' : 'Sembunyikan password',
                  child: InkResponse(
                    onTap: () => setState(() => _obscured = !_obscured),
                    radius: 24,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Icon(
                        _obscured ? TablerIcons.eye : TablerIcons.eye_off,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                ?widget.suffix,
            ],
          ),
        ),
      ),
    );
  }
}

/// Search input with a clear button while it holds text.
class NineSearchInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  /// Called after the text was emptied with the clear button.
  final VoidCallback onClear;
  final ValueChanged<String>? onSubmitted;

  const NineSearchInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => NineFormField(
        controller: controller,
        hint: hint,
        icon: TablerIcons.search,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        suffix: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(TablerIcons.x, size: 16, color: AppColors.ink),
                onPressed: () {
                  controller.clear();
                  onClear();
                },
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
        borderRadius: AppRadius.fieldRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: nineFieldDecoration(active: isOpen, hasError: hasError),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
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
      margin: const EdgeInsets.only(top: 8),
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
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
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
                      constraints: const BoxConstraints(minHeight: 48),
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

/// Obsidian Black primary (or white outlined secondary) pill action.
/// A [height] below 48 only changes how it looks: the touch area stays 48px
/// per Apple Human Interface Guidelines.
class NinePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;
  final bool secondary;

  /// Crisp white fill with black ink, for primary actions placed on dark Obsidian cards.
  final bool onDark;
  final bool isLoading;
  final double height;

  /// As wide as its label instead of filling the row.
  final bool compact;

  const NinePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.secondary = false,
    this.onDark = false,
    this.isLoading = false,
    this.height = 48,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground, borderColor) = switch ((secondary, onDark)) {
      (true, true) => (
          AppColors.textInverse.withValues(alpha: 0.12),
          AppColors.textInverse,
          AppColors.textInverse.withValues(alpha: 0.2),
        ),
      (true, false) => (AppColors.surface, AppColors.ink, AppColors.border),
      (false, true) => (AppColors.surface, AppColors.ink, null),
      (false, false) => (AppColors.ink, AppColors.textInverse, null),
    };
    // Loading keeps the full colours; only a missing action looks disabled.
    final fade = onPressed == null && !isLoading ? 0.45 : 1.0;
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(alpha: fade),
        disabledForegroundColor: foreground.withValues(alpha: fade),
        side: borderColor != null ? BorderSide(color: borderColor) : null,
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        textStyle: height < 44 ? AppTextStyles.labelMedium : AppTextStyles.button,
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading)
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
            )
          else ...[
            if (leading != null) ...[
              Icon(leading, size: 18),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Icon(trailing, size: 16),
            ],
          ],
        ],
      ),
    );
  }
}
