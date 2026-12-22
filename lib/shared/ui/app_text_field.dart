import 'package:flutter/material.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

/// Material 3 Expressive text field built from the `app/DESIGN.md` tokens.
///
/// The label sits above the `surfaceContainerLowest` container, whose border
/// switches from [AppColors.outlineVariant] to [AppColors.primary] on focus
/// and to [AppColors.error] when [errorText] is set. The optional
/// [prefixText] renders inside the field (for `Bs.`) and the error message is
/// announced as a live region.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixText,
    this.keyboardType,
    this.onChanged,
    this.errorText,
    this.obscure = false,
    this.enabled = true,
    this.maxLines = 1,
    this.focusNode,
    this.semanticLabel,
  });

  static const Key surfaceKey = ValueKey<String>('AppTextField.surface');
  static const Key errorKey = ValueKey<String>('AppTextField.error');

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? prefixText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final bool obscure;
  final bool enabled;
  final int? maxLines;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _internalFocusNode;
  bool _focused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _focused = _focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)
          ?.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
      _focused = _focusNode.hasFocus;
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasFocus;
    if (hasFocus != _focused) {
      setState(() => _focused = hasFocus);
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _internalFocusNode)
        ?.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    final borderColor = hasError
        ? AppColors.error
        : (_focused ? AppColors.primary : AppColors.outlineVariant);
    final borderWidth = hasError || _focused ? 1.5 : 1.0;
    final hasPrefix =
        widget.prefixText != null && widget.prefixText!.isNotEmpty;
    final isMultiline = !widget.obscure && (widget.maxLines ?? 1) > 1;

    Widget field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      onChanged: widget.onChanged,
      obscureText: widget.obscure,
      enabled: widget.enabled,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      style: AppTypography.bodyLg.copyWith(
        color: AppColors.onSurface,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.outline),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        counterText: '',
      ),
    );

    if (widget.semanticLabel != null) {
      field = Semantics(label: widget.semanticLabel, child: field);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              widget.label!,
              style: AppTypography.labelSm.copyWith(
                fontSize: 11.5,
                height: 16 / 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        Container(
          key: AppTextField.surfaceKey,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadii.standard.lg),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            crossAxisAlignment: isMultiline
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: <Widget>[
              if (hasPrefix) ...<Widget>[
                Padding(
                  padding: EdgeInsets.only(top: isMultiline ? 13 : 0),
                  child: Text(
                    widget.prefixText!,
                    style: AppTypography.labelSm.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(child: field),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Semantics(
              key: AppTextField.errorKey,
              container: true,
              liveRegion: true,
              child: Text(
                widget.errorText!,
                style: AppTypography.bodyMd.copyWith(color: AppColors.error),
              ),
            ),
          ),
      ],
    );
  }
}
