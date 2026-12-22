import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/finance/view/widgets/faro_finance_common.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';
import 'package:vessel_app/shared/utils/ming_cute_icons_map.dart';

class _FaroColorOption {
  const _FaroColorOption(this.color, this.label);

  final Color color;
  final String label;
}

const List<_FaroColorOption> _curatedColors = <_FaroColorOption>[
  _FaroColorOption(FaroColors.orange, 'Naranja'),
  _FaroColorOption(FaroColors.pink, 'Rosa'),
  _FaroColorOption(FaroColors.lavenderDeep, 'Lavanda'),
  _FaroColorOption(FaroColors.mintDeep, 'Menta'),
  _FaroColorOption(FaroColors.purple, 'Morado'),
  _FaroColorOption(FaroColors.butterSoft, 'Mantequilla'),
  _FaroColorOption(FaroColors.peach, 'Durazno'),
  _FaroColorOption(FaroColors.apricot, 'Albaricoque'),
];

const List<_FaroColorOption> _extraColors = <_FaroColorOption>[
  _FaroColorOption(FaroColors.spark, 'Chispa'),
  _FaroColorOption(FaroColors.rose, 'Rosa intenso'),
  _FaroColorOption(FaroColors.green, 'Verde profundo'),
  _FaroColorOption(FaroColors.mintInk, 'Menta oscuro'),
  _FaroColorOption(FaroColors.pinkInk, 'Rosa profundo'),
  _FaroColorOption(FaroColors.purpleInk, 'Morado profundo'),
  _FaroColorOption(FaroColors.purpleSoft, 'Morado suave'),
  _FaroColorOption(FaroColors.lavender, 'Lavanda clara'),
  _FaroColorOption(FaroColors.lavenderStream, 'Arroyo lavanda'),
  _FaroColorOption(FaroColors.butter, 'Mantequilla clara'),
  _FaroColorOption(FaroColors.apricotDeep, 'Albaricoque profundo'),
  _FaroColorOption(FaroColors.orangeDeep, 'Naranja profundo'),
];

Future<void> showFaroAddCategorySheet(BuildContext hostContext) {
  return showFaroFinanceSheet<void>(
    hostContext,
    title: 'Nueva Categoría',
    subtitle: 'Vista previa en vivo',
    leadingIcon: MingCuteIcons.mgc_tag_line,
    builder: (_) => const _FaroAddCategorySheetBody(),
  );
}

class _FaroAddCategorySheetBody extends ConsumerStatefulWidget {
  const _FaroAddCategorySheetBody();

  @override
  ConsumerState<_FaroAddCategorySheetBody> createState() =>
      _FaroAddCategorySheetBodyState();
}

class _FaroAddCategorySheetBodyState
    extends ConsumerState<_FaroAddCategorySheetBody> {
  final TextEditingController _nameController = TextEditingController();
  String _type = 'expense';
  Color _selectedColor = FaroColors.orange;
  String _selectedIconName = 'mgc_coin_line';
  String _iconSearchQuery = '';
  String? _nameError;
  bool _showMoreColors = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _colorLabel {
    for (final option in <_FaroColorOption>[
      ..._curatedColors,
      ..._extraColors,
    ]) {
      if (option.color.toARGB32() == _selectedColor.toARGB32()) {
        return option.label;
      }
    }
    return 'Personalizado';
  }

  Color get _iconInk => _selectedColor.computeLuminance() < 0.42
      ? FaroColors.paper
      : FaroColors.ink;

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'El nombre es requerido');
      return;
    }
    setState(() {
      _saving = true;
      _nameError = null;
    });
    final errorMessage = await ref.read(financeVmProvider.notifier).addCategory(
          name: name,
          type: _type,
          icon: _selectedIconName,
          color: _selectedColor.toARGB32(),
        );
    if (!mounted) return;
    if (errorMessage == null) {
      faroFinanceSnack(context, '¡Categoría guardada con éxito!');
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
      faroFinanceSnack(context, errorMessage, error: true);
    }
  }

  Widget _colorDot(_FaroColorOption option) {
    final selected =
        option.color.toARGB32() == _selectedColor.toARGB32();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FaroPressable(
      key: ValueKey<String>('category_color_${option.label}'),
      onTap: () => setState(() => _selectedColor = option.color),
      semanticLabel: 'Color ${option.label}',
      selected: selected,
      scale: 0.96,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: reduce ? Duration.zero : FaroMotion.state,
            curve: FaroMotion.springCurve,
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: option.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? FaroColors.ink : FaroColors.hairline,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: selected
                ? Icon(
                    MingCuteIcons.mgc_check_line,
                    size: 17,
                    color: option.color.computeLuminance() < 0.42
                        ? FaroColors.paper
                        : FaroColors.ink,
                  )
                : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewName =
        _nameController.text.trim().isEmpty ? 'Vista previa' : _nameController.text.trim();
    final filteredIcons = mingCuteIconsMap.keys
        .where((key) => key.toLowerCase().contains(_iconSearchQuery))
        .toList();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: FaroColors.paperWarm,
            borderRadius: BorderRadius.circular(FaroRadii.xl),
            border: Border.all(color: FaroColors.hairline),
          ),
          child: Row(
            children: <Widget>[
              AnimatedContainer(
                duration: reduce ? Duration.zero : FaroMotion.state,
                curve: FaroMotion.ease,
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _selectedColor,
                  borderRadius: BorderRadius.circular(FaroRadii.md),
                ),
                child: Icon(
                  mingCuteIconsMap[_selectedIconName] ??
                      MingCuteIcons.mgc_tag_line,
                  key: ValueKey<String>(_selectedIconName),
                  size: 26,
                  color: _iconInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      previewName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.titleSection.copyWith(
                        color: FaroColors.ink,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_type == 'expense' ? 'Gasto' : 'Ingreso'} · Color $_colorLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.labelXs.copyWith(
                        fontSize: 9.5,
                        color: FaroColors.ink.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FaroFinanceSegmented(
          keyPrefix: 'category_type',
          selected: _type,
          onChanged: (value) => setState(() => _type = value),
          options: const <FaroFinanceSegmentOption>[
            FaroFinanceSegmentOption(
              value: 'expense',
              label: 'Gasto',
              icon: MingCuteIcons.mgc_arrow_left_down_line,
            ),
            FaroFinanceSegmentOption(
              value: 'income',
              label: 'Ingreso',
              icon: MingCuteIcons.mgc_arrow_right_up_line,
            ),
          ],
        ),
        const SizedBox(height: 14),
        FaroFinanceTextField(
          key: const ValueKey('category_name_field'),
          controller: _nameController,
          label: 'Nombre de la categoría',
          errorText: _nameError,
          onChanged: (_) {
            if (_nameError != null) {
              setState(() => _nameError = null);
            } else {
              setState(() {});
            }
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Color de la categoría',
                style: FaroText.titleSection.copyWith(
                  color: FaroColors.ink,
                ),
              ),
            ),
            FaroPressable(
              onTap: () => setState(() => _showMoreColors = !_showMoreColors),
              semanticLabel:
                  _showMoreColors ? 'Ocultar paleta' : 'Más colores',
              scale: 0.96,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _showMoreColors ? 'Ocultar paleta' : 'Más colores',
                      style: FaroText.labelXs.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: FaroColors.purpleInk,
                      ),
                    ),
                    const Icon(
                      MingCuteIcons.mgc_arrow_right_line,
                      size: 13,
                      color: FaroColors.purpleInk,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _curatedColors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (context, index) => _colorDot(_curatedColors[index]),
          ),
        ),
        if (_showMoreColors) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: FaroColors.paperWarm,
              borderRadius: BorderRadius.circular(FaroRadii.lg),
              border: Border.all(color: FaroColors.hairline),
            ),
            child: Wrap(
              spacing: 2,
              runSpacing: 2,
              children: _extraColors.map(_colorDot).toList(),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Icono de la categoría',
          style: FaroText.titleSection.copyWith(color: FaroColors.ink),
        ),
        const SizedBox(height: 8),
        FaroFinanceTextField(
          key: const ValueKey('category_icon_search'),
          hint: 'Buscar icono',
          onChanged: (value) {
            setState(() => _iconSearchQuery = value.toLowerCase());
          },
        ),
        const SizedBox(height: 10),
        Container(
          height: 164,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: FaroColors.paperWarm,
            borderRadius: BorderRadius.circular(FaroRadii.lg),
            border: Border.all(color: FaroColors.hairline),
          ),
          child: filteredIcons.isEmpty
              ? Center(
                  child: Text(
                    'Sin iconos para esa búsqueda.',
                    style: FaroText.bodyMd.copyWith(
                      color: FaroColors.ink.withValues(alpha: 0.72),
                    ),
                  ),
                )
              : GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: filteredIcons.length,
                  itemBuilder: (context, index) {
                    final iconKey = filteredIcons[index];
                    final selected = iconKey == _selectedIconName;
                    return FaroPressable(
                      onTap: () =>
                          setState(() => _selectedIconName = iconKey),
                      semanticLabel: 'Icono $iconKey',
                      selected: selected,
                      scale: 0.96,
                      child: AnimatedContainer(
                        duration: reduce ? Duration.zero : FaroMotion.state,
                        curve: FaroMotion.ease,
                        decoration: BoxDecoration(
                          color: selected
                              ? _selectedColor
                              : FaroColors.paper,
                          borderRadius: BorderRadius.circular(FaroRadii.sm),
                          border: Border.all(
                            color: selected
                                ? _selectedColor
                                : FaroColors.hairline,
                          ),
                        ),
                        child: Icon(
                          mingCuteIconsMap[iconKey] ??
                              MingCuteIcons.mgc_tag_line,
                          size: 21,
                          color: selected
                              ? _iconInk
                              : FaroColors.ink.withValues(alpha: 0.72),
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 20),
        FaroFinanceButton(
          key: const ValueKey('category_submit_button'),
          label: 'Agregar Categoría',
          enabled: !_saving,
          onPressed: _submit,
        ),
      ],
    );
  }
}
