import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enums.dart';
import '../models/widget_model.dart';
import '../providers/providers.dart';
import '../utils/constants.dart';
import '../services/formula_engine.dart';

class PropertyPanel extends ConsumerStatefulWidget {
  const PropertyPanel({super.key});

  @override
  ConsumerState<PropertyPanel> createState() => _PropertyPanelState();
}

class _PropertyPanelState extends ConsumerState<PropertyPanel> {
  int _tabIndex = 0;
  final List<String> _tabs = ['General', 'Data', 'Alarm', 'Style'];

  @override
  Widget build(BuildContext context) {
    final widget = ref.watch(selectedWidgetProvider);
    if (widget == null) {
      return Container(
        width: 288,
        color: const Color(0xFF1E293B),
        child: const Center(
          child: Text('Select a widget\nto edit properties',
              style: TextStyle(color: Color(0xFF64748B)), textAlign: TextAlign.center),
        ),
      );
    }

    return Container(
      width: 240,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header (compact)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
            ),
            child: Row(
              children: [
                Text(widget.type.icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${widget.type.label} - ${widget.label}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () => ref.read(selectedWidgetIdProvider.notifier).state = null,
                  child: const Icon(Icons.close, color: Colors.white54, size: 16),
                ),
              ],
            ),
          ),
          // Tabs (compact)
          Container(
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF334155)))),
            child: Row(
              children: _tabs.asMap().entries.map((entry) {
                final i = entry.key;
                final label = entry.value;
                final active = _tabIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tabIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: active ? Colors.blue : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(label,
                          style: TextStyle(
                            color: active ? Colors.blue : Colors.white54,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // Content with scroll
          Flexible(
            child: ListView(
              padding: const EdgeInsets.all(10),
              shrinkWrap: true,
              children: [
                if (_tabIndex == 0) ..._buildGeneralTab(widget),
                if (_tabIndex == 1) ..._buildDataTab(widget),
                if (_tabIndex == 2) ..._buildAlarmTab(widget),
                if (_tabIndex == 3) ..._buildStyleTab(widget),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
        const SizedBox(height: 2),
        child,
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _textField(String label, String value, Function(String) onChanged) {
    return _field(
      label,
      SizedBox(
        height: 32,
        child: TextField(
          controller: TextEditingController(text: value)..selection = TextSelection.fromPosition(TextPosition(offset: value.length)),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          onChanged: onChanged,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            filled: true,
            fillColor: Colors.black.withValues(alpha: 0.3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF475569)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _numberField(String label, double value, Function(double) onChanged) {
    return _textField(label, value.toString(), (v) => onChanged(double.tryParse(v) ?? value));
  }

  Widget _boolField(String label, bool value, Function(bool) onChanged) {
    return _field(
      label,
      GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: value ? Colors.green : const Color(0xFF475569),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(value ? 'Enabled' : 'Disabled',
              style: TextStyle(color: value ? Colors.white : Colors.white70, fontSize: 11)),
        ),
      ),
    );
  }

  Widget _colorField(String label, String hex, Function(String) onChanged) {
    return _field(
      label,
      GestureDetector(
        onTap: () => _showColorPicker(hex, onChanged),
        child: Container(
          height: 30,
          decoration: BoxDecoration(
            color: colorFromHex(hex),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white24),
          ),
          child: Center(
            child: Text(colorToHex(colorFromHex(hex)),
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  void _showColorPicker(String current, Function(String) onChanged) {
    final colors = [
      '#EF4444', '#F97316', '#F59E0B', '#EAB308', '#84CC16',
      '#22C55E', '#10B981', '#14B8A6', '#06B6D4', '#3B82F6',
      '#6366F1', '#8B5CF6', '#A855F7', '#EC4899', '#F43F5E',
      '#64748B', '#475569', '#334155', '#1E293B', '#FFFFFF',
      '#000000',
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Select Color', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: 300,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: colors.map((hex) {
              final isSelected = colorToHex(colorFromHex(hex)).toLowerCase() ==
                  colorToHex(colorFromHex(current)).toLowerCase();
              return GestureDetector(
                onTap: () {
                  onChanged(hex);
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorFromHex(hex),
                    borderRadius: BorderRadius.circular(6),
                    border: isSelected
                        ? Border.all(color: Colors.white, width: 3)
                        : Border.all(color: Colors.white24),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  // ========== TABS ==========
  List<Widget> _buildGeneralTab(ScadaWidget w) {
    final isStatic = !w.type.isDataWidget;
    return [
      _textField('Label', w.label, (v) => _update(w.copyWith(label: v))),
      Row(
        children: [
          Expanded(child: _numberField('X', w.x, (v) => _update(w.copyWith(x: v)))),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Y', w.y, (v) => _update(w.copyWith(y: v)))),
        ],
      ),
      Row(
        children: [
          Expanded(child: _numberField('Width', w.width, (v) => _update(w.copyWith(width: v)))),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Height', w.height, (v) => _update(w.copyWith(height: v)))),
        ],
      ),
      _numberField('Rotation', w.staticRotation, (v) => _update(w.copyWith(staticRotation: v))),

      // ====== فیلدهای مخصوص ویجت‌های گرافیکی ======
      if (w.type == WidgetType.staticLabel) ...[
        _textField('Text', w.staticText, (v) => _update(w.copyWith(staticText: v))),
        _numberField('Font Size', w.staticFontSize, (v) => _update(w.copyWith(staticFontSize: v))),
        _colorField('Font Color', w.staticFontColor, (v) => _update(w.copyWith(staticFontColor: v))),
        _boolField('Bold', w.staticBold, (v) => _update(w.copyWith(staticBold: v))),
      ],
      if (w.type == WidgetType.staticImage) ...[
        _textField('Image URL', w.staticImageUrl, (v) => _update(w.copyWith(staticImageUrl: v))),
      ],
      if (w.type == WidgetType.staticShape) ...[
        _field('Shape', DropdownButtonFormField<String>(
          initialValue: w.staticShapeType,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'rectangle', child: Text('Rectangle')),
            DropdownMenuItem(value: 'circle', child: Text('Circle')),
            DropdownMenuItem(value: 'ellipse', child: Text('Ellipse')),
            DropdownMenuItem(value: 'diamond', child: Text('Diamond')),
          ],
          onChanged: (v) => _update(w.copyWith(staticShapeType: v ?? 'rectangle')),
        )),
        _colorField('Fill Color', w.staticShapeColor, (v) => _update(w.copyWith(staticShapeColor: v))),
        _boolField('Filled', w.staticFilled, (v) => _update(w.copyWith(staticFilled: v))),
        _numberField('Border Width', w.staticShapeBorder, (v) => _update(w.copyWith(staticShapeBorder: v))),
        _colorField('Border Color', w.staticBorderColor, (v) => _update(w.copyWith(staticBorderColor: v))),
      ],
      if (w.type == WidgetType.staticPipe) ...[
        _field('Direction', DropdownButtonFormField<String>(
          initialValue: w.staticPipeDirection,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'horizontal', child: Text('Horizontal ─')),
            DropdownMenuItem(value: 'vertical', child: Text('Vertical │')),
            DropdownMenuItem(value: 'elbow_right', child: Text('Elbow ┘')),
            DropdownMenuItem(value: 'elbow_left', child: Text('Elbow └')),
            DropdownMenuItem(value: 'tee_right', child: Text('Tee ┤')),
            DropdownMenuItem(value: 'tee_down', child: Text('Tee ┴')),
            DropdownMenuItem(value: 'cross', child: Text('Cross ┼')),
          ],
          onChanged: (v) => _update(w.copyWith(staticPipeDirection: v ?? 'horizontal')),
        )),
        _colorField('Pipe Color', w.staticPipeColor, (v) => _update(w.copyWith(staticPipeColor: v))),
        _numberField('Pipe Width', w.staticPipeWidth, (v) => _update(w.copyWith(staticPipeWidth: v))),
      ],
      if (w.type == WidgetType.pipeFlanged) ...[
        _field('Pipe Type', DropdownButtonFormField<String>(
          initialValue: w.pipeFlangedSubtype,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'straight', child: Text('Straight ─')),
            DropdownMenuItem(value: 'straight_v', child: Text('Straight Vertical │')),
            DropdownMenuItem(value: 'elbow_90_ur', child: Text('Elbow ┐ (Up-Right)')),
            DropdownMenuItem(value: 'elbow_90_dl', child: Text('Elbow └ (Down-Left)')),
            DropdownMenuItem(value: 'elbow_90_ul', child: Text('Elbow ┘ (Up-Left)')),
            DropdownMenuItem(value: 'elbow_90_dr', child: Text('Elbow ┌ (Down-Right)')),
            DropdownMenuItem(value: 'tee_h', child: Text('Tee ┬ (Branch Up)')),
            DropdownMenuItem(value: 'tee_l', child: Text('Tee ├ (Branch Left)')),
            DropdownMenuItem(value: 'tee_r', child: Text('Tee ┤ (Branch Right)')),
            DropdownMenuItem(value: 'cross', child: Text('Cross ┼')),
            DropdownMenuItem(value: 'reducing_tee', child: Text('Reducing Tee')),
          ],
          onChanged: (v) => _update(w.copyWith(pipeFlangedSubtype: v ?? 'straight')),
        )),
        _colorField('Pipe Color', w.pipeFlangedColor, (v) => _update(w.copyWith(pipeFlangedColor: v))),
        _numberField('Pipe Width', w.pipeFlangedWidth, (v) => _update(w.copyWith(pipeFlangedWidth: v))),
        _numberField('Flange Size', w.pipeFlangedFlangeSize, (v) => _update(w.copyWith(pipeFlangedFlangeSize: v.clamp(1.5, 4.0)))),
        _numberField('Bolt Count', w.pipeFlangedBoltCount.toDouble(), (v) => _update(w.copyWith(pipeFlangedBoltCount: v.round().clamp(2, 8)))),
      ],
      if (w.type == WidgetType.staticPanel) ...[
        _textField('Title', w.staticPanelTitle, (v) => _update(w.copyWith(staticPanelTitle: v))),
        _colorField('Title Color', w.staticShapeColor, (v) => _update(w.copyWith(staticShapeColor: v))),
        _colorField('Border Color', w.staticBorderColor, (v) => _update(w.copyWith(staticBorderColor: v))),
      ],
      if (w.type == WidgetType.staticIcon) ...[
        _field('Icon', DropdownButtonFormField<String>(
          initialValue: w.staticIconName,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'star', child: Text('⭐ Star')),
            DropdownMenuItem(value: 'warning', child: Text('⚠️ Warning')),
            DropdownMenuItem(value: 'fire', child: Text('🔥 Fire')),
            DropdownMenuItem(value: 'water', child: Text('💧 Water')),
            DropdownMenuItem(value: 'bolt', child: Text('⚡ Bolt')),
            DropdownMenuItem(value: 'gear', child: Text('⚙️ Gear')),
            DropdownMenuItem(value: 'tank', child: Text('🛢️ Tank')),
            DropdownMenuItem(value: 'pump', child: Text('💨 Pump')),
            DropdownMenuItem(value: 'alert', child: Text('🚨 Alert')),
            DropdownMenuItem(value: 'power', child: Text('🔋 Power')),
            DropdownMenuItem(value: 'factory', child: Text('🏭 Factory')),
            DropdownMenuItem(value: 'nuclear', child: Text('☢️ Nuclear')),
          ],
          onChanged: (v) => _update(w.copyWith(staticIconName: v ?? 'star')),
        )),
      ],
      if (w.type == WidgetType.staticLine) ...[
        _colorField('Line Color', w.staticShapeColor, (v) => _update(w.copyWith(staticShapeColor: v))),
        _numberField('Thickness', w.staticShapeBorder, (v) => _update(w.copyWith(staticShapeBorder: v))),
      ],
      if (w.type == WidgetType.staticArrow) ...[
        _field('Direction', DropdownButtonFormField<String>(
          initialValue: w.staticArrowDir,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'right', child: Text('→ Right')),
            DropdownMenuItem(value: 'left', child: Text('← Left')),
            DropdownMenuItem(value: 'up', child: Text('↑ Up')),
            DropdownMenuItem(value: 'down', child: Text('↓ Down')),
          ],
          onChanged: (v) => _update(w.copyWith(staticArrowDir: v ?? 'right')),
        )),
        _colorField('Arrow Color', w.staticShapeColor, (v) => _update(w.copyWith(staticShapeColor: v))),
      ],

      // ====== فیلدهای Data Table ======
      if (w.type == WidgetType.dataTable) ...[
        Row(children: [
          Expanded(child: _numberField('Rows', w.tableRows.toDouble(), (v) {
            final newRows = v.toInt().clamp(1, 20);
            _update(w.copyWith(tableRows: newRows));
          })),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Cols', w.tableCols.toDouble(), (v) {
            final newCols = v.toInt().clamp(1, 10);
            _update(w.copyWith(tableCols: newCols));
          })),
        ]),
        _boolField('Show Header', w.tableShowHeader, (v) => _update(w.copyWith(tableShowHeader: v))),
        _boolField('Alarm Cell Coloring', w.tableAlarmColoring, (v) => _update(w.copyWith(tableAlarmColoring: v))),
        _boolField('Show Quality Icon', w.tableShowQualityIcon, (v) => _update(w.copyWith(tableShowQualityIcon: v))),
        _colorField('Header Color', w.tableHeaderColor, (v) => _update(w.copyWith(tableHeaderColor: v))),
        _colorField('Border Color', w.tableBorderColor, (v) => _update(w.copyWith(tableBorderColor: v))),
        const SizedBox(height: 8),
        _field('Cell Bindings', Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tap cell to bind tag (${w.tableCells.length} bound)',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
            const SizedBox(height: 4),
            const SizedBox(height: 4),
            const Text('Tip: tap a bound cell again to change tag. Merge settings are edited per cell in the web preview.',
                style: TextStyle(color: Color(0xFF475569), fontSize: 8)),
            const SizedBox(height: 4),
            SizedBox(
              height: (w.tableRows * 28.0).clamp(56, 200),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: w.tableCols,
                  crossAxisSpacing: 2, mainAxisSpacing: 2,
                  childAspectRatio: 2.5,
                ),
                itemCount: w.tableRows * w.tableCols,
                itemBuilder: (ctx, idx) {
                  final r = idx ~/ w.tableCols;
                  final c = idx % w.tableCols;
                  final cell = w.tableCells.cast<Map<String, dynamic>?>().firstWhere(
                    (e) => e != null && e['row'] == r && e['col'] == c,
                    orElse: () => null,
                  );
                  final bound = cell != null && cell['tagId'] != null && cell['tagId'].toString().isNotEmpty;
                  return GestureDetector(
                    onTap: () => _showCellTagSelector(w, r, c),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bound ? Colors.blue.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: bound ? Colors.blue.withValues(alpha: 0.4) : const Color(0xFF475569), width: 0.5),
                      ),
                      child: Center(
                        child: Text(
                          bound ? (cell['tagName']?.toString() ?? '🏷️') : '[$r,$c]',
                          style: TextStyle(color: bound ? Colors.blue : const Color(0xFF64748B), fontSize: 7),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        )),
      ],

      // ====== فیلدهای Animated Path ======
      if (w.type == WidgetType.animatedPath) ...[
        _field('Direction', DropdownButtonFormField<String>(
          initialValue: w.pathDirection,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'horizontal', child: Text('→ Horizontal')),
            DropdownMenuItem(value: 'vertical', child: Text('↓ Vertical')),
            DropdownMenuItem(value: 'elbow_right', child: Text('↳ Elbow Right')),
            DropdownMenuItem(value: 'elbow_left', child: Text('↲ Elbow Left')),
            DropdownMenuItem(value: 'elbow_down', child: Text('↴ Elbow Down')),
            DropdownMenuItem(value: 'elbow_up', child: Text('↱ Elbow Up')),
            DropdownMenuItem(value: 'tee_right', child: Text('┤ Tee Right')),
            DropdownMenuItem(value: 'tee_down', child: Text('┴ Tee Down')),
            DropdownMenuItem(value: 'cross', child: Text('┼ Cross')),
          ],
          onChanged: (v) => _update(w.copyWith(pathDirection: v ?? 'horizontal')),
        )),
        _colorField('Flow Color', w.pathFlowColor, (v) => _update(w.copyWith(pathFlowColor: v))),
        _colorField('Pipe Color', w.staticPipeColor, (v) => _update(w.copyWith(staticPipeColor: v))),
        _numberField('Pipe Width', w.pathWidth, (v) => _update(w.copyWith(pathWidth: v))),
        _numberField('Speed', w.pathSpeed, (v) => _update(w.copyWith(pathSpeed: v))),
        _numberField('Lanes', w.pathLanes.toDouble(), (v) => _update(w.copyWith(pathLanes: v.toInt().clamp(1, 6)))),
        _textField('Display Text', w.pathDisplayText, (v) => _update(w.copyWith(pathDisplayText: v))),
        _boolField('Flowing', w.pathFlowing, (v) => _update(w.copyWith(pathFlowing: v))),
        _boolField('Reverse Flow', w.pathReverse, (v) => _update(w.copyWith(pathReverse: v))),
      ],

      // ====== فیلدهای SPC/Trend ======
      if (w.type == WidgetType.spcChart) ...[
        _numberField('UCL', w.spcUcl, (v) => _update(w.copyWith(spcUcl: v))),
        _numberField('LCL', w.spcLcl, (v) => _update(w.copyWith(spcLcl: v))),
        _numberField('Target (CL)', w.spcTarget, (v) => _update(w.copyWith(spcTarget: v))),
      ],
      if (w.type == WidgetType.trendChart || w.type == WidgetType.spcChart) ...[
        _numberField('History Points', w.trendPoints.toDouble(), (v) => _update(w.copyWith(trendPoints: v.toInt()))),
      ],

      // ====== فیلدهای Bar/Segment/Indicator ======
      if (w.type == WidgetType.singleSegmentBar ||
          w.type == WidgetType.batchSegmentBar ||
          w.type == WidgetType.singleIndicatorBar ||
          w.type == WidgetType.batchIndicatorBar) ...[
        _field('Orientation', DropdownButtonFormField<String>(
          initialValue: w.barOrientation,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: const [
            DropdownMenuItem(value: 'vertical', child: Text('│ Vertical')),
            DropdownMenuItem(value: 'horizontal', child: Text('─ Horizontal')),
          ],
          onChanged: (v) => _update(w.copyWith(barOrientation: v ?? 'vertical')),
        )),
        _numberField('Bar Thickness (0=auto)', w.barThickness, (v) => _update(w.copyWith(barThickness: v.clamp(0.0, 200.0)))),
        if (w.type == WidgetType.batchSegmentBar || w.type == WidgetType.batchIndicatorBar) ...[
          _numberField('Gap between items', w.barGap, (v) => _update(w.copyWith(barGap: v))),
        ],
        // Flags
        if (w.type == WidgetType.singleSegmentBar || w.type == WidgetType.singleIndicatorBar) ...[
          _boolField('Show Zones', w.barShowZones, (v) => _update(w.copyWith(barShowZones: v))),
        ],
        if (w.type == WidgetType.singleIndicatorBar || w.type == WidgetType.batchIndicatorBar) ...[
          _boolField('Show Markers', w.barShowMarkers, (v) => _update(w.copyWith(barShowMarkers: v))),
        ],
        if (w.type == WidgetType.singleIndicatorBar) ...[
          _boolField('Show Pointer', w.barShowPointer, (v) => _update(w.copyWith(barShowPointer: v))),
        ],
        _boolField('Show Values', w.barShowValues, (v) => _update(w.copyWith(barShowValues: v))),
        _boolField('Show Labels', w.barShowLabels, (v) => _update(w.copyWith(barShowLabels: v))),
        // Zone editor برای single types
        if ((w.type == WidgetType.singleSegmentBar || w.type == WidgetType.singleIndicatorBar) && w.segmentZones.isNotEmpty) ...[
          _field('Segment Zones', Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: w.segmentZones.asMap().entries.map((entry) {
              final z = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Container(width: 12, height: 12,
                        decoration: BoxDecoration(
                          color: colorFromHex(z['color'] as String? ?? '#22C55E'),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text('${z['label']}',
                          style: const TextStyle(color: Colors.white70, fontSize: 9)),
                      const Spacer(),
                      Text('${z['value']}',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                    ],
                  ),
                ),
              );
            }).toList(),
          )),
        ],
        // Item editor برای batch types
        if (w.type == WidgetType.batchSegmentBar || w.type == WidgetType.batchIndicatorBar) ...[
          _field('${w.barItems.length} items', GestureDetector(
            onTap: () => _editBarItems(w),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.edit, size: 12, color: Colors.blue),
                  SizedBox(width: 4),
                  Text('Tap to edit items',
                      style: TextStyle(color: Colors.blue, fontSize: 10)),
                ],
              ),
            ),
          )),
        ],
        // Marker editor برای indicator types
        if (w.type == WidgetType.singleIndicatorBar && w.barShowMarkers) ...[
          _field('Threshold Markers', Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: w.barMarkers.asMap().entries.map((entry) {
              final m = entry.value;
              return Container(
                padding: const EdgeInsets.all(3),
                margin: const EdgeInsets.only(bottom: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Row(
                  children: [
                    Container(width: 8, height: 1,
                      color: colorFromHex(m['color'] as String? ?? '#EF4444'),
                    ),
                    const SizedBox(width: 4),
                    Text('${m['label']} @ ${m['value']}',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 8)),
                  ],
                ),
              );
            }).toList(),
          )),
        ],
      ],

      // ====== فیلدهای مخصوص ویجت محاسباتی ======
      if (w.type == WidgetType.calculated) ...[
        _field('Formula', Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 60,
              child: TextField(
                controller: TextEditingController(text: w.calcFormula),
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'monospace'),
                onChanged: (v) => _update(w.copyWith(calcFormula: v)),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.all(6),
                  filled: true,
                  fillColor: Colors.black.withValues(alpha: 0.3),
                  hintText: '({TT-101} + {TT-102}) / 2',
                  hintStyle: TextStyle(color: Colors.purple.withValues(alpha: 0.3), fontSize: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: const BorderSide(color: Color(0xFF475569)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            // Validation
            Builder(builder: (ctx) {
              final validation = FormulaEngine.validate(w.calcFormula, w.calcInputTags);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: validation.valid ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(validation.valid ? Icons.check_circle : Icons.error,
                        size: 12, color: validation.valid ? Colors.green : Colors.red),
                    const SizedBox(width: 4),
                    Expanded(child: Text(
                      validation.valid ? 'Valid (test: ${validation.testResult?.toStringAsFixed(2)})' : validation.error ?? 'Error',
                      style: TextStyle(fontSize: 9, color: validation.valid ? Colors.green : Colors.red),
                    )),
                  ],
                ),
              );
            }),
          ],
        )),
        // Quick function buttons
        _field('Functions', Wrap(
          spacing: 3, runSpacing: 3,
          children: [
            ...['AVG', 'MIN', 'MAX', 'SUM', 'ABS', 'SQRT', 'IF', 'POW', 'ROUND'],
            if (w.calcIsDigital) ...['AND', 'OR', 'NOT', 'XOR', 'MAJORITY', 'COUNT_TRUE', 'LATCH', 'BOOL']
            else ...['AND', 'OR'],
          ].map((fn) =>
            GestureDetector(
              onTap: () {
                final newFormula = '${w.calcFormula}$fn()';
                _update(w.copyWith(calcFormula: newFormula));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
                ),
                child: Text(fn, style: const TextStyle(color: Colors.purple, fontSize: 9, fontFamily: 'monospace')),
              ),
            ),
          ).toList(),
        )),
        // نوع خروجی: آنالوگ یا دیجیتال
        _boolField('Digital Output (0/1)', w.calcIsDigital, (v) => _update(w.copyWith(calcIsDigital: v))),

        _field('Display As', DropdownButtonFormField<String>(
          initialValue: w.calcDisplayAs,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: w.calcIsDigital ? const [
            DropdownMenuItem(value: 'led', child: Text('🔴 LED')),
            DropdownMenuItem(value: 'switch', child: Text('🔲 Switch')),
            DropdownMenuItem(value: 'status', child: Text('🚦 Status')),
          ] : const [
            DropdownMenuItem(value: 'digital', child: Text('🔢 Digital Display')),
            DropdownMenuItem(value: 'gauge', child: Text('🔘 Gauge')),
            DropdownMenuItem(value: 'bar', child: Text('📊 Bar')),
            DropdownMenuItem(value: 'text', child: Text('📝 Text')),
          ],
          onChanged: (v) => _update(w.copyWith(calcDisplayAs: v ?? (w.calcIsDigital ? 'led' : 'digital'))),
        )),

        // تنظیمات دیجیتال
        if (w.calcIsDigital) ...[
          _textField('True Label', w.calcTrueLabel, (v) => _update(w.copyWith(calcTrueLabel: v))),
          _textField('False Label', w.calcFalseLabel, (v) => _update(w.copyWith(calcFalseLabel: v))),
          _colorField('True Color', w.calcTrueColor, (v) => _update(w.copyWith(calcTrueColor: v))),
          _colorField('False Color', w.calcFalseColor, (v) => _update(w.copyWith(calcFalseColor: v))),
          _boolField('Blink on True', w.calcBlinkOnTrue, (v) => _update(w.copyWith(calcBlinkOnTrue: v))),
        ],

        _numberField('Refresh (ms)', w.calcRefreshMs.toDouble(), (v) => _update(w.copyWith(calcRefreshMs: v.toInt()))),
        // Used tags
        if (w.calcFormula.isNotEmpty)
          _field('Used Tags', Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: FormulaEngine.extractTags(w.calcFormula).map((tag) =>
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text('🏷️ $tag', style: const TextStyle(color: Colors.blue, fontSize: 10)),
              ),
            ).toList(),
          )),
      ],

      // ====== فیلدهای PieChart ======
      if (w.type == WidgetType.pieChart) ...[
        _field('Info', Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text('Pie Chart displays distribution using tag history data.\nEach segment = 1 data point.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
        )),
      ],

      // ====== فیلدهای مخصوص ویجت‌های داده‌ای ======
      if (!isStatic) ...[
        _field('Unit', DropdownButtonFormField<String>(
          initialValue: Constants.units.contains(w.unit) ? w.unit : '',
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: _inputDecoration(),
          items: Constants.units.map((u) {
            return DropdownMenuItem(value: u, child: Text(u.isEmpty ? '(none)' : u));
          }).toList(),
          onChanged: (v) => _update(w.copyWith(unit: v ?? '')),
        )),
        Row(children: [
          Expanded(child: _numberField('Min', w.minValue, (v) => _update(w.copyWith(minValue: v)))),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Max', w.maxValue, (v) => _update(w.copyWith(maxValue: v)))),
        ]),
        Row(children: [
          Expanded(child: _numberField('Zero', w.zero, (v) => _update(w.copyWith(zero: v)))),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Span', w.span, (v) => _update(w.copyWith(span: v)))),
        ]),
        Row(children: [
          Expanded(child: _numberField('Offset', w.offset, (v) => _update(w.copyWith(offset: v)))),
          const SizedBox(width: 8),
          Expanded(child: _numberField('Multiplier', w.multiplier, (v) => _update(w.copyWith(multiplier: v)))),
        ]),
      ],
      if (w.states.isNotEmpty)
        _field('States', Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // لیست stateها
            ...w.states.entries.map((entry) {
              final stateKey = entry.key;
              final state = entry.value;
              final isActive = w.currentState == stateKey;
              return Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isActive ? Colors.blue.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActive ? Colors.blue.withValues(alpha: 0.3) : const Color(0xFF334155),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Color dot
                        GestureDetector(
                          onTap: () => _showColorPicker(state.color, (newColor) {
                            final newStates = Map<String, StateConfig>.from(w.states);
                            newStates[stateKey] = StateConfig(
                              label: state.label,
                              color: newColor,
                              tagId: state.tagId,
                              blink: state.blink,
                              blinkSpeed: state.blinkSpeed,
                              imageUrl: state.imageUrl,
                            );
                            _update(w.copyWith(states: newStates));
                          }),
                          child: Container(
                            width: 14, height: 14,
                            decoration: BoxDecoration(
                              color: colorFromHex(state.color),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(color: Colors.white24),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // State key label
                        Text(stateKey,
                            style: TextStyle(
                              color: isActive ? Colors.blue : Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            )),
                        if (isActive)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.check_circle, size: 10, color: Colors.blue),
                          ),
                        const Spacer(),
                        // Activate button
                        GestureDetector(
                          onTap: () => _update(w.copyWith(currentState: stateKey)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Text('Activate',
                                style: TextStyle(color: Colors.blue, fontSize: 8)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Remove state
                        if (w.states.length > 1)
                          GestureDetector(
                            onTap: () {
                              final newStates = Map<String, StateConfig>.from(w.states);
                              newStates.remove(stateKey);
                              _update(w.copyWith(
                                states: newStates,
                                currentState: w.currentState == stateKey
                                    ? newStates.keys.first
                                    : w.currentState,
                              ));
                            },
                            child: const Icon(Icons.close, size: 12, color: Colors.red),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        // Label field
                        Expanded(
                          child: SizedBox(
                            height: 24,
                            child: TextField(
                              controller: TextEditingController(text: state.label)
                                ..selection = TextSelection.fromPosition(
                                    TextPosition(offset: state.label.length)),
                              style: const TextStyle(color: Colors.white, fontSize: 10),
                              decoration: const InputDecoration(
                                hintText: 'Label',
                                hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                filled: true,
                                fillColor: Color(0xFF0F172A),
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (v) {
                                final newStates = Map<String, StateConfig>.from(w.states);
                                newStates[stateKey] = StateConfig(
                                  label: v,
                                  color: state.color,
                                  tagId: state.tagId,
                                  blink: state.blink,
                                  blinkSpeed: state.blinkSpeed,
                                  imageUrl: state.imageUrl,
                                );
                                _update(w.copyWith(states: newStates));
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => _showStateTagSelector(state, (tagId) {
                            final newStates = Map<String, StateConfig>.from(w.states);
                            newStates[stateKey] = StateConfig(
                              label: state.label,
                              color: state.color,
                              tagId: tagId,
                              blink: state.blink,
                              blinkSpeed: state.blinkSpeed,
                              imageUrl: state.imageUrl,
                            );
                            _update(w.copyWith(states: newStates));
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: state.tagId != null && state.tagId!.isNotEmpty
                                  ? Colors.green.withValues(alpha: 0.15)
                                  : Colors.grey.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(
                                color: state.tagId != null && state.tagId!.isNotEmpty
                                    ? Colors.green.withValues(alpha: 0.4)
                                    : Colors.grey.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.tag, size: 10,
                                    color: state.tagId != null && state.tagId!.isNotEmpty
                                        ? Colors.green : Colors.white54),
                                const SizedBox(width: 2),
                                Text(
                                  state.tagId != null && state.tagId!.isNotEmpty
                                      ? state.tagId!.split('.').last
                                      : 'Tag',
                                  style: TextStyle(
                                    color: state.tagId != null && state.tagId!.isNotEmpty
                                        ? Colors.green : Colors.white54,
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Image URL field + File picker button
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 24,
                            child: TextField(
                              controller: TextEditingController(text: state.imageUrl)
                                ..selection = TextSelection.fromPosition(
                                    TextPosition(offset: state.imageUrl.length)),
                              style: const TextStyle(color: Colors.cyan, fontSize: 10),
                              decoration: const InputDecoration(
                                hintText: 'Image URL or 📁 pick',
                                hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                filled: true,
                                fillColor: Color(0xFF0F172A),
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.image, size: 12, color: Color(0xFF64748B)),
                              ),
                              onChanged: (v) {
                                final newStates = Map<String, StateConfig>.from(w.states);
                                newStates[stateKey] = StateConfig(
                                  label: state.label,
                                  color: state.color,
                                  tagId: state.tagId,
                                  blink: state.blink,
                                  blinkSpeed: state.blinkSpeed,
                                  imageUrl: v,
                                );
                                _update(w.copyWith(states: newStates));
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        // File picker button
                        GestureDetector(
                          onTap: () => _pickStateImage((dataUri) {
                            final newStates = Map<String, StateConfig>.from(w.states);
                            newStates[stateKey] = StateConfig(
                              label: state.label,
                              color: state.color,
                              tagId: state.tagId,
                              blink: state.blink,
                              blinkSpeed: state.blinkSpeed,
                              imageUrl: dataUri,
                            );
                            _update(w.copyWith(states: newStates));
                          }),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: Colors.cyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.cyan.withValues(alpha: 0.4)),
                            ),
                            child: const Icon(Icons.folder_open, size: 13, color: Colors.cyan),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            // Add state button
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () {
                final count = w.states.length;
                final newKey = 'state${count + 1}';
                final newStates = Map<String, StateConfig>.from(w.states);
                newStates[newKey] = const StateConfig(label: 'New', color: '#3B82F6');
                _update(w.copyWith(states: newStates));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, size: 12, color: Colors.green),
                    SizedBox(width: 4),
                    Text('Add State',
                        style: TextStyle(color: Colors.green, fontSize: 10)),
                  ],
                ),
              ),
            ),
          ],
        )),
    ];
  }

  List<Widget> _buildDataTab(ScadaWidget w) {
    return [
      // ====== TAG BINDING بصری ======
      _field('Bind to Tag', GestureDetector(
        onTap: () => _showTagSelector(w),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: w.boundTagId != null ? Colors.blue.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: w.boundTagId != null ? Colors.blue.withValues(alpha: 0.5) : const Color(0xFF475569)),
          ),
          child: Row(
            children: [
              Icon(Icons.label, size: 14, color: w.boundTagId != null ? Colors.blue : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Expanded(child: Text(
                w.boundTagId ?? 'Select tag...',
                style: TextStyle(color: w.boundTagId != null ? Colors.blue : const Color(0xFF64748B), fontSize: 11),
                overflow: TextOverflow.ellipsis,
              )),
              if (w.boundTagId != null)
                GestureDetector(
                  onTap: () => _update(w.copyWith(boundTagId: '')),
                  child: const Icon(Icons.close, size: 14, color: Colors.red),
                ),
            ],
          ),
        ),
      )),

      // ====== PAGE LINK ======
      _field('Link to Page', GestureDetector(
        onTap: () => _showPageSelector(w),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: w.linkedPageId != null ? Colors.purple.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: w.linkedPageId != null ? Colors.purple.withValues(alpha: 0.5) : const Color(0xFF475569)),
          ),
          child: Row(
            children: [
              Icon(Icons.link, size: 14, color: w.linkedPageId != null ? Colors.purple : const Color(0xFF64748B)),
              const SizedBox(width: 6),
              Expanded(child: Text(
                w.linkedPageId != null ? '→ ${w.linkedPageId!.substring(0, 8)}...' : 'No link (tap to set)',
                style: TextStyle(color: w.linkedPageId != null ? Colors.purple : const Color(0xFF64748B), fontSize: 11),
                overflow: TextOverflow.ellipsis,
              )),
              if (w.linkedPageId != null)
                GestureDetector(
                  onTap: () => _update(w.copyWith(linkedPageId: '')),
                  child: const Icon(Icons.close, size: 14, color: Colors.red),
                ),
            ],
          ),
        ),
      )),

      const Divider(color: Color(0xFF334155), height: 20),

      _field(
        'Protocol',
        DropdownButtonFormField<ProtocolType>(
          initialValue: w.dataSource.protocol,
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: _inputDecoration(),
          items: ProtocolType.values.map((p) {
            return DropdownMenuItem(value: p, child: Text(p.label));
          }).toList(),
          onChanged: (p) => _update(w.copyWith(dataSource: w.dataSource.copyWith(protocol: p))),
        ),
      ),
      if (w.dataSource.protocol == ProtocolType.mqtt) ...[
        _textField('MQTT Broker', w.dataSource.mqttBroker ?? '', (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(mqttBroker: v)))),
        _textField('MQTT Topic', w.dataSource.mqttTopic ?? '', (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(mqttTopic: v)))),
        _numberField('MQTT Port', w.dataSource.mqttPort.toDouble(), (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(mqttPort: v.toInt())))),
      ],
      if (w.dataSource.protocol == ProtocolType.modbusTcp) ...[
        _textField('Modbus Host', w.dataSource.modbusHost ?? '', (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(modbusHost: v)))),
        _numberField('Modbus Port', w.dataSource.modbusPort.toDouble(), (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(modbusPort: v.toInt())))),
        _numberField('Unit ID', w.dataSource.modbusUnitId.toDouble(), (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(modbusUnitId: v.toInt())))),
        _numberField('Register', w.dataSource.modbusRegister.toDouble(), (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(modbusRegister: v.toInt())))),
        _field(
          'Register Type',
          DropdownButtonFormField<ModbusRegisterType>(
            initialValue: w.dataSource.modbusRegisterType,
            dropdownColor: const Color(0xFF1E293B),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: _inputDecoration(),
            items: ModbusRegisterType.values.map((t) {
              return DropdownMenuItem(value: t, child: Text(t.name.toUpperCase()));
            }).toList(),
            onChanged: (t) => _update(w.copyWith(dataSource: w.dataSource.copyWith(modbusRegisterType: t))),
          ),
        ),
      ],
      _numberField('Poll Interval (ms)', w.dataSource.pollInterval.toDouble(), (v) => _update(w.copyWith(dataSource: w.dataSource.copyWith(pollInterval: v.toInt())))),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: w.connectionStatus == ConnectionStatus.connected
                        ? Colors.green
                        : w.connectionStatus == ConnectionStatus.disconnected
                            ? Colors.red
                            : Colors.amber,
                  ),
                ),
                const SizedBox(width: 8),
                Text(w.connectionStatus.name.toUpperCase(),
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
            if (w.lastDataTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Last: ${w.lastDataTime!.toLocal().toString().substring(11, 19)}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildAlarmTab(ScadaWidget w) {
    return [
      _boolField('Alarms Enabled', w.alarm.enabled, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(enabled: v)))),
      if (w.alarm.enabled) ...[
        Row(
          children: [
            Expanded(child: _numberField('High', w.alarm.highThreshold, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(highThreshold: v))))),
            const SizedBox(width: 8),
            Expanded(child: _numberField('Low', w.alarm.lowThreshold, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(lowThreshold: v))))),
          ],
        ),
        Row(
          children: [
            Expanded(child: _numberField('HH', w.alarm.highHighThreshold, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(highHighThreshold: v))))),
            const SizedBox(width: 8),
            Expanded(child: _numberField('LL', w.alarm.lowLowThreshold, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(lowLowThreshold: v))))),
          ],
        ),
        _colorField('Normal Color', w.alarm.normalColor, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(normalColor: v)))),
        _colorField('Warning Color', w.alarm.warningColor, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(warningColor: v)))),
        _colorField('Alarm Color', w.alarm.alarmColor, (v) => _update(w.copyWith(alarm: w.alarm.copyWith(alarmColor: v)))),
      ],
    ];
  }

  List<Widget> _buildStyleTab(ScadaWidget w) {
    return [
      _boolField('Transparent BG', w.bgTransparent, (v) => _update(w.copyWith(bgTransparent: v))),
      _boolField('Frameless', w.frameless, (v) => _update(w.copyWith(frameless: v))),
      if (!w.bgTransparent) ...[
        _colorField('Background', w.backgroundColor, (v) => _update(w.copyWith(backgroundColor: v))),
        _field(
          'BG Opacity: ${(w.bgOpacity * 100).toInt()}%',
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: Colors.blue,
              inactiveTrackColor: const Color(0xFF334155),
              thumbColor: Colors.blue,
              overlayColor: Colors.blue.withValues(alpha: 0.2),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: w.bgOpacity,
              min: 0,
              max: 1,
              divisions: 20,
              onChanged: (v) => _update(w.copyWith(bgOpacity: v)),
            ),
          ),
        ),
      ],
      _colorField('Primary', w.primaryColor, (v) => _update(w.copyWith(primaryColor: v))),
      _colorField('Secondary', w.secondaryColor, (v) => _update(w.copyWith(secondaryColor: v))),
      _colorField('Text', w.textColor, (v) => _update(w.copyWith(textColor: v))),
      _colorField('Active', w.activeColor, (v) => _update(w.copyWith(activeColor: v))),
      _colorField('Inactive', w.inactiveColor, (v) => _update(w.copyWith(inactiveColor: v))),
      _boolField('Animated', w.animated, (v) => _update(w.copyWith(animated: v))),
    ];
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Color(0xFF475569)),
      ),
    );
  }

  void _update(ScadaWidget updated) {
    ref.read(currentPageProvider.notifier).updateWidget(updated);
  }

  // ====== TAG SELECTOR DIALOG ======
  void _showTagSelector(ScadaWidget w) async {
    final api = ref.read(apiServiceProvider);
    List<Map<String, dynamic>> tags = [];
    try {
      final res = await api.get('/tags');
      tags = List<Map<String, dynamic>>.from(res['tags'] ?? []);
    } catch (_) {}

    if (!mounted) return;
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      title: const Text('🏷️ Select Tag', style: TextStyle(color: Colors.white, fontSize: 14)),
      content: SizedBox(
        width: 350, height: 400,
        child: tags.isEmpty
            ? const Center(child: Text('No tags found', style: TextStyle(color: Color(0xFF64748B))))
            : Material(
                color: Colors.transparent,
                child: ListView.builder(
                  itemCount: tags.length,
                  itemBuilder: (_, i) {
                    final t = tags[i];
                    final selected = w.boundTagId == t['name'];
                    return ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor: Colors.blue.withValues(alpha: 0.1),
                    leading: Container(width: 8, height: 8, decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (t['isActive'] == true) ? Colors.green : Colors.grey,
                    )),
                    title: Text(t['name'] ?? '', style: TextStyle(color: selected ? Colors.blue : Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    subtitle: Text('${t['group'] ?? ''} • ${t['protocol'] ?? ''} • ${t['unit'] ?? ''}',
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                    onTap: () {
                      _update(w.copyWith(
                        boundTagId: t['name'],
                        label: t['name'],
                        unit: t['unit'] ?? w.unit,
                      ));
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
      ],
    ));
  }

  // ====== CELL TAG SELECTOR ======
  void _showCellTagSelector(ScadaWidget w, int row, int col) async {
    final api = ref.read(apiServiceProvider);
    List<Map<String, dynamic>> tags = [];
    try {
      final res = await api.get('/tags');
      tags = List<Map<String, dynamic>>.from(res['tags'] ?? []);
    } catch (_) {}

    final existing = w.tableCells.cast<Map<String, dynamic>?>().firstWhere(
      (e) => e != null && e['row'] == row && e['col'] == col,
      orElse: () => null,
    );
    int rowSpan = ((existing?['rowSpan'] ?? 1) as num).toInt();
    int colSpan = ((existing?['colSpan'] ?? 1) as num).toInt();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: Text('🏷️ Bind Cell [$row, $col]', style: const TextStyle(color: Colors.white, fontSize: 14)),
          content: SizedBox(
            width: 350,
            height: 430,
            child: Column(
              children: [
                // Merge controls
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Merge Cell', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Row Span', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
                                DropdownButtonFormField<int>(
                                  initialValue: rowSpan,
                                  dropdownColor: const Color(0xFF1E293B),
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                  decoration: _inputDecoration(),
                                  items: List.generate(4, (i) => i + 1).map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
                                  onChanged: (v) => setDialogState(() => rowSpan = v ?? 1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Col Span', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
                                DropdownButtonFormField<int>(
                                  initialValue: colSpan,
                                  dropdownColor: const Color(0xFF1E293B),
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                  decoration: _inputDecoration(),
                                  items: List.generate(4, (i) => i + 1).map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
                                  onChanged: (v) => setDialogState(() => colSpan = v ?? 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Clear button
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      final cells = List<Map<String, dynamic>>.from(w.tableCells);
                      cells.removeWhere((c) => c['row'] == row && c['col'] == col);
                      _update(w.copyWith(tableCells: cells));
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: const Center(child: Text('✕ Clear Binding', style: TextStyle(color: Colors.red, fontSize: 11))),
                    ),
                  ),
                ),

                // Tag list
                Expanded(
                  child: tags.isEmpty
                      ? const Center(child: Text('No tags', style: TextStyle(color: Color(0xFF64748B))))
                      : Material(color: Colors.transparent, child: ListView.builder(
                          itemCount: tags.length,
                          itemBuilder: (_, i) {
                            final t = tags[i];
                            return ListTile(
                              dense: true,
                              leading: Container(width: 8, height: 8, decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (t['isActive'] == true) ? Colors.green : Colors.grey,
                              )),
                              title: Text(t['name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                              subtitle: Text('${t['group'] ?? ''} • ${t['unit'] ?? ''}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                              onTap: () {
                                final cells = List<Map<String, dynamic>>.from(w.tableCells);
                                cells.removeWhere((c) => c['row'] == row && c['col'] == col);
                                cells.add({
                                  'row': row,
                                  'col': col,
                                  'rowSpan': rowSpan,
                                  'colSpan': colSpan,
                                  'tagId': t['name'],
                                  'tagName': t['name'],
                                  'tagDesc': t['description'] ?? '',
                                  'unit': t['unit'] ?? '',
                                  'value': t['lastValue'],
                                  'quality': t['quality'] ?? 'unknown',
                                  'alarmColor': t['alarmEnabled'] == true && t['lastValue'] != null
                                      ? (((t['lastValue'] as num).toDouble() > ((t['highAlarm'] ?? 999999) as num).toDouble()) ||
                                             ((t['lastValue'] as num).toDouble() < ((t['lowAlarm'] ?? -999999) as num).toDouble()))
                                          ? '#EF4444'
                                          : null
                                      : null,
                                });
                                _update(w.copyWith(tableCells: cells));
                                Navigator.pop(ctx);
                              },
                            );
                          },
                        )),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }

  // ====== BAR ITEMS EDITOR DIALOG ======
  void _editBarItems(ScadaWidget w) async {
    final newItems = List<Map<String, dynamic>>.from(w.barItems);
    final labelCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '50');
    final unitCtrl = TextEditingController();
    String selectedColor = w.primaryColor;
    String? selectedTagName;
    final colors = ['#3B82F6', '#22C55E', '#EF4444', '#EAB308', '#8B5CF6', '#EC4899', '#14B8A6', '#F97316'];

    // Fetch available tags for the dialog
    final api = ref.read(apiServiceProvider);
    List<Map<String, dynamic>> availableTags = [];
    try {
      final res = await api.get('/tags');
      availableTags = List<Map<String, dynamic>>.from(res['tags'] ?? []);
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Edit Bar Items', style: TextStyle(color: Colors.white, fontSize: 14)),
          content: SizedBox(
            width: 400,
            height: 480,
            child: Column(
              children: [
                // Add new item form
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 30,
                              child: TextField(
                                controller: labelCtrl,
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                                decoration: const InputDecoration(
                                  hintText: 'Label',
                                  hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  filled: true,
                                  fillColor: Color(0xFF0F172A),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 50,
                            height: 30,
                            child: TextField(
                              controller: valueCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                              decoration: const InputDecoration(
                                hintText: 'Val',
                                hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                                contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                filled: true,
                                fillColor: Color(0xFF0F172A),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 40,
                            height: 30,
                            child: TextField(
                              controller: unitCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                              decoration: const InputDecoration(
                                hintText: 'U',
                                hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 10),
                                contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                                filled: true,
                                fillColor: Color(0xFF0F172A),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () {
                              final val = double.tryParse(valueCtrl.text) ?? 0;
                              final item = <String, dynamic>{
                                'label': labelCtrl.text.isNotEmpty ? labelCtrl.text : 'Item ${newItems.length + 1}',
                                'value': val,
                                'unit': unitCtrl.text,
                                'color': selectedColor,
                              };
                              if (selectedTagName != null) {
                                item['tagId'] = selectedTagName;
                              }
                              newItems.add(item);
                              labelCtrl.clear();
                              valueCtrl.text = '50';
                              unitCtrl.clear();
                              selectedTagName = null;
                              setDialogState(() {});
                            },
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(Icons.add, color: Colors.white, size: 16),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          ...colors.map((c) => GestureDetector(
                            onTap: () => setDialogState(() => selectedColor = c),
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: colorFromHex(c),
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                  color: selectedColor == c ? Colors.white : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                          )),
                          const SizedBox(width: 4),
                          // Tag selector button
                          GestureDetector(
                            onTap: () {
                              if (availableTags.isEmpty) return;
                              _showBarItemTagSelector(ctx, availableTags, (tagName) {
                                selectedTagName = tagName;
                                setDialogState(() {});
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: selectedTagName != null
                                    ? Colors.green.withValues(alpha: 0.2)
                                    : Colors.grey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                  color: selectedTagName != null ? Colors.green : Colors.grey,
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.tag, size: 10, color: Colors.white70),
                                  const SizedBox(width: 2),
                                  Text(
                                    selectedTagName != null ? selectedTagName!.split('.').last : 'Tag',
                                    style: TextStyle(
                                      color: selectedTagName != null ? Colors.green : Colors.white54,
                                      fontSize: 8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Items list
                Expanded(
                  child: newItems.isEmpty
                      ? const Center(child: Text('No items. Add one above.', style: TextStyle(color: Color(0xFF64748B))))
                      : ListView.builder(
                          itemCount: newItems.length,
                          itemBuilder: (_, idx) {
                            final item = newItems[idx];
                            final hasTag = item['tagId'] != null && item['tagId'].toString().isNotEmpty;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 3),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 12, height: 12,
                                    decoration: BoxDecoration(
                                      color: colorFromHex(item['color'] as String? ?? '#3B82F6'),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${item['label'] ?? ''}',
                                            style: const TextStyle(color: Colors.white, fontSize: 11)),
                                        if (hasTag)
                                          Text('🔗 ${item['tagId']}',
                                              style: const TextStyle(color: Color(0xFF22C55E), fontSize: 8)),
                                      ],
                                    ),
                                  ),
                                  Text('${item['value'] ?? 0} ${item['unit'] ?? ''}',
                                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                                  const SizedBox(width: 4),
                                  // Tag selector for existing item
                                  if (availableTags.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        _showBarItemTagSelector(ctx, availableTags, (tagName) {
                                          newItems[idx] = {...item, 'tagId': tagName};
                                          setDialogState(() {});
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: hasTag
                                              ? Colors.green.withValues(alpha: 0.15)
                                              : Colors.grey.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                        child: Icon(
                                          hasTag ? Icons.link : Icons.link,
                                          size: 12,
                                          color: hasTag ? Colors.green : Colors.grey,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () {
                                      newItems.removeAt(idx);
                                      setDialogState(() {});
                                    },
                                    child: const Icon(Icons.close, color: Colors.red, size: 14),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                _update(w.copyWith(barItems: newItems));
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  /// Show a compact tag selector for bar items
  // ====== STATE TAG SELECTOR DIALOG ======
  void _pickStateImage(Function(String) onSelected) async {
    const allowedExtensions = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'];

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;

      if (bytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not read file'), backgroundColor: Colors.red),
          );
        }
        return;
      }

      // محدودیت سایز: حداکثر 500 کیلوبایت
      if (bytes.length > 500 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image too large! Maximum 500 KB allowed.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // آپلود به سرور
      try {
        final api = ref.read(apiServiceProvider);
        final base64Data = base64Encode(bytes);
        final imageUrl = await api.uploadImage(
          filename: file.name,
          base64Data: base64Data,
        );

        onSelected(imageUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ ${file.name} uploaded (${(bytes.length / 1024).toStringAsFixed(1)} KB)'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File picker error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showStateTagSelector(StateConfig state, Function(String) onSelected) async {
    final api = ref.read(apiServiceProvider);
    List<Map<String, dynamic>> tags = [];
    try {
      final res = await api.get('/tags');
      tags = List<Map<String, dynamic>>.from(res['tags'] ?? []);
    } catch (_) {}

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('🏷️ Select Tag for State', style: TextStyle(color: Colors.white, fontSize: 13)),
        content: SizedBox(
          width: 300, height: 400,
          child: Column(
            children: [
              // Current binding and clear option
              if (state.tagId != null && state.tagId!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      onSelected('');
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: Center(
                        child: Text('✕ Clear: ${state.tagId}',
                            style: const TextStyle(color: Colors.red, fontSize: 10)),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: tags.isEmpty
                    ? const Center(child: Text('No tags', style: TextStyle(color: Color(0xFF64748B))))
                    : Material(color: Colors.transparent, child: ListView.builder(
                        itemCount: tags.length,
                        itemBuilder: (_, i) {
                          final t = tags[i];
                          return ListTile(
                            dense: true,
                            leading: Container(
                              width: 6, height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: (t['isActive'] == true) ? Colors.green : Colors.grey,
                              ),
                            ),
                            title: Text(t['name'] ?? '',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
                            subtitle: Text('${t['group'] ?? ''} • ${t['unit'] ?? ''}',
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                            onTap: () {
                              onSelected(t['name'].toString());
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      )),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }

  void _showBarItemTagSelector(BuildContext parentCtx, List<Map<String, dynamic>> tags, Function(String) onSelected) {
    showDialog(
      context: parentCtx,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('🏷️ Select Tag for Bar Item', style: TextStyle(color: Colors.white, fontSize: 13)),
        content: SizedBox(
          width: 300, height: 400,
          child: tags.isEmpty
              ? const Center(child: Text('No tags', style: TextStyle(color: Color(0xFF64748B))))
              : Material(color: Colors.transparent, child: ListView.builder(
                  itemCount: tags.length,
                  itemBuilder: (_, i) {
                    final t = tags[i];
                    return ListTile(
                      dense: true,
                      leading: Container(
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (t['isActive'] == true) ? Colors.green : Colors.grey,
                        ),
                      ),
                      title: Text(t['name'] ?? '',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
                      subtitle: Text('${t['group'] ?? ''} • ${t['unit'] ?? ''}',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                      onTap: () {
                        onSelected(t['name'].toString());
                        Navigator.pop(ctx);
                      },
                    );
                  },
                )),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }

  // ====== PAGE SELECTOR DIALOG ======
  void _showPageSelector(ScadaWidget w) async {
    final api = ref.read(apiServiceProvider);
    List<Map<String, dynamic>> pages = [];
    try {
      final res = await api.get('/pages');
      pages = (res['pages'] as List).map((p) => p as Map<String, dynamic>).toList();
    } catch (_) {}

    if (!mounted) return;
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      title: const Text('📄 Link to Page', style: TextStyle(color: Colors.white, fontSize: 14)),
      content: SizedBox(
        width: 350, height: 300,
        child: pages.isEmpty
            ? const Center(child: Text('No pages found', style: TextStyle(color: Color(0xFF64748B))))
            : Material(color: Colors.transparent, child: ListView.builder(
                itemCount: pages.length,
                itemBuilder: (_, i) {
                  final p = pages[i];
                  final selected = w.linkedPageId == p['id'];
                  return ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor: Colors.purple.withValues(alpha: 0.1),
                    leading: const Icon(Icons.dashboard, color: Color(0xFF64748B), size: 16),
                    title: Text(p['title'] ?? 'Untitled', style: TextStyle(color: selected ? Colors.purple : Colors.white, fontSize: 12)),
                    onTap: () {
                      _update(w.copyWith(linkedPageId: p['id']));
                      Navigator.pop(ctx);
                    },
                  );
                },
              )),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
      ],
    ));
  }
}

