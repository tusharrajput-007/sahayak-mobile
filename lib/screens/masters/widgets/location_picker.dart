import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

const _india = LatLng(22.5, 82.5);
const _startZoom = 5.0;
const _pinZoom = 11.0;
const _minZoom = 4.0;
const _maxZoom = 18.0;
const _height = 280.0;
const _buttonSize = 36.0;
const _pinSize = 24.0;
const _pinTouchSize = 48.0;

/// The pin's drag must win against the map's own, which starts after about 18 px.
const _pinDragSlop = 4.0;

double _round(double degrees) => double.parse(degrees.toStringAsFixed(6));

/// A map to choose a place: a tap puts the pin there, dragging the pin moves it, "Go to" jumps
/// to one of [places].
class LocationPicker extends StatefulWidget {
  final LatLng? value;

  /// Gets at most 6 decimals; null = "Clear pin".
  final ValueChanged<LatLng?> onChanged;

  /// Lookup rows with "id", "label", "lat" and "lon"; those without a position are left out.
  final List<dynamic> places;
  final String placesLabel;
  final ValueChanged<String> onPlace;

  /// What a screen reader says for the map.
  final String label;

  const LocationPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.places,
    required this.placesLabel,
    required this.onPlace,
    required this.label,
  });

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _map = MapController();

  /// Where the pin is while a finger moves it.
  LatLng? _dragged;

  List<dynamic> _placed(List<dynamic> places) => [
    ...places.where((p) => p['lat'] != null && p['lon'] != null),
  ];

  @override
  void initState() {
    super.initState();
    _afterBuild(_showPlaces);
  }

  @override
  void didUpdateWidget(LocationPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      final isNew = oldWidget.value == null;
      _afterBuild(() => _showPin(isNew: isNew));
    } else if (widget.places != oldWidget.places) {
      _afterBuild(_showPlaces);
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _afterBuild(VoidCallback action) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) action();
      });

  void _showPin({required bool isNew}) {
    final pin = widget.value;
    if (pin == null) return;
    final camera = _map.camera;
    if (isNew) {
      _map.move(pin, max(camera.zoom, _pinZoom));
    } else if (!camera.visibleBounds.contains(pin)) {
      _map.move(pin, camera.zoom);
    }
  }

  /// Without a pin: the area of the places, e.g. the chosen state.
  void _showPlaces() {
    final placed = _placed(widget.places);
    if (widget.value != null || placed.isEmpty) return;
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([for (final p in placed) _pointOf(p)]),
        padding: const EdgeInsets.all(16),
        maxZoom: 9,
      ),
    );
  }

  LatLng _pointOf(dynamic place) => LatLng(
    (place['lat'] as num).toDouble(),
    (place['lon'] as num).toDouble(),
  );

  void _goTo(String? id) {
    final place = widget.places.where((p) => p['id'] == id).firstOrNull;
    if (place == null) return;
    final point = _pointOf(place);
    _map.move(point, _pinZoom);
    widget.onChanged(point);
    widget.onPlace(place['label']);
  }

  void _put(LatLng point) =>
      widget.onChanged(LatLng(_round(point.latitude), _round(point.longitude)));

  void _onDrag(DragUpdateDetails details) {
    final camera = _map.camera;
    final from = camera.latLngToScreenOffset(_dragged ?? widget.value!);
    setState(
      () => _dragged = camera.screenOffsetToLatLng(from + details.delta),
    );
  }

  void _onDragEnd() {
    final point = _dragged;
    if (point == null) return;
    setState(() => _dragged = null);
    _put(point);
  }

  void _zoomBy(double step) => _map.move(
    _map.camera.center,
    (_map.camera.zoom + step).clamp(_minZoom, _maxZoom),
  );

  @override
  Widget build(BuildContext context) {
    final placed = _placed(widget.places);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (placed.isNotEmpty)
          SearchableSelect(
            options: [for (final p in placed) Option(p['id'], p['label'])],
            value: null,
            placeholder: widget.placesLabel,
            onChanged: _goTo,
          ),
        Row(
          spacing: 6,
          children: [
            Icon(LucideIcons.crosshair, size: 14, color: c.mutedForeground),
            const Expanded(
              child: MutedText(
                'Click the map to place the pin; drag it to adjust.',
                style: kTextXs,
              ),
            ),
          ],
        ),
        if (widget.value != null)
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              'Clear pin',
              icon: LucideIcons.mapPinOff,
              kind: ButtonKind.ghost,
              size: ButtonSize.small,
              onPressed: () => widget.onChanged(null),
            ),
          ),
        Container(
          height: _height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kRadiusLg),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(kRadiusLg),
          ),
          child: Stack(
            children: [
              Semantics(label: widget.label, child: _buildMap(c)),
              Positioned(left: 10, top: 10, child: _ZoomButtons(_zoomBy)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMap(AppColors c) {
    final pin = _dragged ?? widget.value;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: widget.value ?? _india,
        initialZoom: widget.value == null ? _startZoom : _pinZoom,
        minZoom: _minZoom,
        maxZoom: _maxZoom,
        backgroundColor: c.muted,
        backgroundGridOptions: null,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, point) => _put(point),
      ),
      children: [
        TileLayer(urlTemplate: kTileUrl, userAgentPackageName: kPackageName),
        if (pin != null)
          MarkerLayer(
            markers: [
              Marker(
                key: const ValueKey('pin'), // the same one while it is dragged
                point: pin,
                width: _pinTouchSize,
                height: _pinTouchSize,
                alignment: Alignment.topCenter, // its lower end is the place
                child: _pin(),
              ),
            ],
          ),
        const _MapCredit(),
      ],
    );
  }

  Widget _pin() => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      PanGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
            PanGestureRecognizer.new,
            (recognizer) => recognizer
              ..dragStartBehavior = DragStartBehavior.down
              ..gestureSettings = const DeviceGestureSettings(
                touchSlop: _pinDragSlop,
              )
              ..onUpdate = _onDrag
              ..onEnd = ((_) => _onDragEnd())
              ..onCancel = _onDragEnd,
          ),
    },
    child: const Align(alignment: Alignment.bottomCenter, child: _Pin()),
  );
}

/// The website's pin: a drop in the main colour with a dot.
class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Transform.rotate(
      angle: -pi / 4,
      child: Container(
        width: _pinSize,
        height: _pinSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.primary,
          border: Border.all(color: c.background, width: 2),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(_pinSize / 2),
            topRight: Radius.circular(_pinSize / 2),
            bottomRight: Radius.circular(_pinSize / 2),
          ),
          boxShadow: kShadowPin,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.background,
            shape: BoxShape.circle,
          ),
          child: const SizedBox.square(dimension: 8),
        ),
      ),
    );
  }
}

class _ZoomButtons extends StatelessWidget {
  final ValueChanged<double> onZoom;

  const _ZoomButtons(this.onZoom);

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.colors.border),
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: SizedBox(
      width: _buttonSize,
      child: Column(
        children: [
          _button('Zoom in', LucideIcons.plus, 1),
          const Divider(),
          _button('Zoom out', LucideIcons.minus, -1),
        ],
      ),
    ),
  );

  Widget _button(String label, IconData icon, double step) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => onZoom(step),
        child: SizedBox.square(
          dimension: _buttonSize,
          child: Icon(icon, size: 14),
        ),
      ),
    ),
  );
}

/// OpenStreetMap asks for this on every map.
class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 11, height: 1.4, color: kMapCreditColor);
    return Align(
      alignment: Alignment.bottomRight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openLink(kMapCreditUrl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          color: Colors.white.withValues(alpha: 0.8),
          child: Text.rich(
            TextSpan(
              text: '© ',
              style: style,
              children: [
                TextSpan(
                  text: 'OpenStreetMap',
                  style: style.colored(kMapCreditLinkColor),
                ),
                const TextSpan(text: ' contributors'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
