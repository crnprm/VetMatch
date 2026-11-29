import 'package:material_ui/material_ui.dart';

import '../../core/place_search.dart';

/// A province or district picker you can type into: "zong" leaves only
/// Zonguldak, and Turkish letters may be typed plain ("corum"). Tapping it
/// empties the box for typing; leaving without a choice puts the old one back.
class PlaceField extends StatefulWidget {
  const PlaceField({
    super.key,
    required this.label,
    required this.places,
    required this.initial,
    required this.onSelected,
    this.enabled = true,
    this.validator,
  });

  final String label;
  final List<String> places;
  final String? initial;
  final ValueChanged<String?> onSelected;
  final bool enabled;
  final FormFieldValidator<String>? validator;

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late String? _selected = widget.initial;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _text.text != (_selected ?? '')) {
        _text.text = _selected ?? '';
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // Only clears the chosen name, never what is being typed.
      onPointerDown: (_) {
        if (widget.enabled && _text.text == (_selected ?? '')) _text.clear();
      },
      child: DropdownMenuFormField<String>(
        controller: _text,
        focusNode: _focus,
        enabled: widget.enabled,
        initialSelection: widget.initial,
        label: Text(widget.label),
        hintText: 'Yazarak ara',
        leadingIcon: const Icon(Icons.search),
        expandedInsets: EdgeInsets.zero,
        menuHeight: 320,
        requestFocusOnTap: true,
        enableFilter: true,
        enableSearch: false,
        inputDecorationTheme: const InputDecorationThemeData(border: OutlineInputBorder()),
        filterCallback: (entries, filter) {
          // The chosen place's own name in the box shows the whole list again.
          if (widget.places.contains(filter)) return entries;
          return [for (final e in entries) if (placeMatches(e.label, filter)) e];
        },
        dropdownMenuEntries: [
          for (final p in widget.places) DropdownMenuEntry(value: p, label: p),
        ],
        onSelected: (v) {
          _selected = v;
          widget.onSelected(v);
        },
        validator: widget.validator,
      ),
    );
  }
}
