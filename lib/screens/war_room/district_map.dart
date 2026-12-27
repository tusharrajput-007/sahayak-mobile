import 'package:flutter_map/flutter_map.dart' hide CircleLayer;
import 'package:latlong2/latlong.dart' hide Path;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/district_painters.dart';
import 'package:sahayak_mobile/screens/war_room/light_map.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// The map with a circle per district. Affected ones have the colour of the level, a size for
/// their open tasks, their name and ripples.
class DistrictMap extends StatefulWidget {
  final List<WarRoomDistrict> districts;
  final int level;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// Another key = another operation center: the map shows its districts again.
  final String fitKey;

  /// Zooms out slightly the first time after a login.
  final bool intro;

  /// Null = as high as its parent, at least [kMapMinHeight].
  final double? height;

  const DistrictMap({
    super.key,
    required this.districts,
    required this.level,
    required this.selectedId,
    required this.onSelect,
    required this.fitKey,
    this.intro = false,
    this.height,
  });

  @override
  State<DistrictMap> createState() => _DistrictMapState();
}

class _DistrictMapState extends State<DistrictMap>
    with TickerProviderStateMixin {
  final _map = MapController();
  final _zoom = ValueNotifier(kMapZoom);
  late final _intro = AnimationController(
    vsync: this,
    duration: kMapIntroDuration,
    value: 1,
  );
  late final _move = AnimationController(vsync: this)..addListener(_onMove);
  MapCamera? _from;
  MapCamera? _to;
  String? _fittedKey;
  bool _isIntroChecked = false;

  Iterable<WarRoomDistrict> get _placed =>
      widget.districts.where((d) => d.hasPosition);

  /// All districts of the state, so the affected ones are seen in context.
  CameraFit? get _fit => _placed.isEmpty
      ? null
      : CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([
            for (final d in _placed) LatLng(d.lat!, d.lon!),
          ]),
          padding: const EdgeInsets.all(kMapFitPadding),
          maxZoom: kMapFitMaxZoom,
          forceIntegerZoomLevel: true,
        );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isIntroChecked) return;
    _isIntroChecked = true;
    if (widget.intro &&
        !MediaQuery.disableAnimationsOf(context) &&
        context.read<Session>().takeMapIntro()) {
      _intro.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(DistrictMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Not on every poll: the user may have moved the map
    if (widget.fitKey != _fittedKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAll();
      });
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _move.dispose();
    _map.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _showAll() {
    final fit = _fit;
    if (fit == null) return;
    setState(() => _fittedKey = widget.fitKey);
    _move.stop();
    _map.fitCamera(fit);
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventNonRotatedSizeChange) _showAll();
    _zoom.value = _map.camera.zoom;
  }

  void _moveTo(MapCamera target, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(target.center, target.zoom);
      return;
    }
    _from = _map.camera;
    _to = target;
    _move
      ..duration = duration
      ..forward(from: 0);
  }

  void _onMove() {
    final t = Curves.easeInOut.transform(_move.value);
    _map.move(
      LatLngTween(begin: _from!.center, end: _to!.center).lerp(t),
      _from!.zoom + (_to!.zoom - _from!.zoom) * t,
    );
  }

  void _zoomBy(double step) {
    // A second tap while the map still moves counts from where it is going
    final from = _move.isAnimating ? _to! : _map.camera;
    final zoom = (from.zoom + step).clamp(kMapMinZoom, kMapMaxZoom);
    _moveTo(from.withPosition(zoom: zoom), kMapZoomDuration);
  }

  void _resetView() {
    final fit = _fit;
    if (fit != null) _moveTo(fit.fit(_map.camera), kMapResetDuration);
  }

  void _onTap(TapPosition tap, LatLng _) {
    final district = districtAt(tap.relative!, _placed, _map.camera);
    if (district != null) widget.onSelect(district.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unplaced = [
      ...widget.districts.where((d) => d.affected && !d.hasPosition),
    ];
    final map = Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kRadiusLg),
            child: ScaleTransition(
              scale: _intro
                  .drive(CurveTween(curve: kMapIntroCurve))
                  .drive(Tween(begin: kMapIntroScale, end: 1)),
              child: Container(
                foregroundDecoration: BoxDecoration(
                  border: Border.all(color: c.border),
                  borderRadius: BorderRadius.circular(kRadiusLg),
                ),
                child: Semantics(
                  label: 'Map of districts. Use the district list to pick one.',
                  child: _buildMap(context),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          top: 12,
          child: ValueListenableBuilder(
            valueListenable: _zoom,
            builder: (context, zoom, _) => _MapButtons(
              onZoomIn: zoom >= kMapMaxZoom ? null : () => _zoomBy(1),
              onZoomOut: zoom <= kMapMinZoom ? null : () => _zoomBy(-1),
              onReset: _resetView,
            ),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.height == null)
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kMapMinHeight),
              child: map,
            ),
          )
        else
          SizedBox(height: widget.height, child: map),
        if (unplaced.isNotEmpty)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const MutedText(
                'Not on the map (no position in Masters): ',
                style: kTextXs,
              ),
              for (final d in unplaced)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextLink(d.name, onTap: () => widget.onSelect(d.id)),
                    if (d != unplaced.last)
                      const MutedText(', ', style: kTextXs),
                  ],
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildMap(BuildContext context) {
    final affected = [..._placed.where((d) => d.affected)];
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: kMapCenter,
        initialZoom: kMapZoom,
        minZoom: kMapMinZoom,
        maxZoom: kMapMaxZoom,
        backgroundColor: kMapBackground,
        backgroundGridOptions: null,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: _onTap,
        onPointerDown: (_, _) => _move.stop(),
        onMapEvent: _onMapEvent,
      ),
      children: [
        ValueListenableBuilder(
          valueListenable: lightMap,
          // Not before the districts are in view: tiles of all India would load first
          builder: (context, isLight, _) =>
              isLight || (_fittedKey == null && _placed.isNotEmpty)
              ? const SizedBox()
              : TileLayer(
                  urlTemplate: kTileUrl,
                  userAgentPackageName: kPackageName,
                ),
        ),
        RippleLayer(districts: affected, color: kLevelColors[widget.level]!),
        CircleLayer(
          districts: [..._placed.where((d) => !d.affected), ...affected],
          color: kLevelColors[widget.level]!,
          selectedId: widget.selectedId,
        ),
        IgnorePointer(
          child: MarkerLayer(
            markers: [for (final d in affected) _nameMarker(context, d)],
          ),
        ),
        ValueListenableBuilder(
          valueListenable: lightMap,
          builder: (context, isLight, _) =>
              isLight ? const SizedBox() : const _MapCredit(),
        ),
      ],
    );
  }

  /// The name starts 2 px under the circle.
  Marker _nameMarker(BuildContext context, WarRoomDistrict district) {
    final halo = Shadow(color: context.colors.background, blurRadius: 3);
    final top = districtRadius(district.openTasks, affected: true) + 2;
    return Marker(
      point: LatLng(district.lat!, district.lon!),
      width: 200,
      height: 160,
      child: Padding(
        padding: EdgeInsets.only(top: 80 + top),
        child: Text(
          district.name,
          textAlign: TextAlign.center,
          style: kText2xs.semibold
              .copyWith(shadows: [halo, halo])
              .colored(context.colors.foreground),
        ),
      ),
    );
  }
}

/// OpenStreetMap asks for this wherever its tiles are shown.
class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) {
    final style = kText2xs.copyWith(height: 1.4).colored(kMapCreditColor);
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

class _MapButtons extends StatelessWidget {
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback onReset;

  const _MapButtons({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(kRadiusLg),
      boxShadow: kShadowMd,
    ),
    child: Material(
      color: context.colors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.colors.border),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: SizedBox(
        width: kMapButtonSize,
        child: Column(
          children: [
            _button('Zoom in', LucideIcons.plus, onZoomIn),
            const Divider(),
            _button('Zoom out', LucideIcons.minus, onZoomOut),
            const Divider(),
            _button(
              'Reset view: show all districts',
              LucideIcons.locateFixed,
              onReset,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _button(String label, IconData icon, VoidCallback? onTap) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: kMapButtonSize,
          child: Opacity(
            opacity: onTap == null ? 0.4 : 1,
            child: Icon(icon, size: 14),
          ),
        ),
      ),
    ),
  );
}

/// What the circles mean.
class MapLegend extends StatelessWidget {
  final int level;

  const MapLegend({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final color = kLevelColors[level]!;
    return Semantics(
      container: true,
      label: 'Map legend',
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          _entry('Affected', [_dot(color, 12, 0.7)]),
          _entry('More open tasks', [
            _dot(color, 8, 0.7),
            _dot(color, 16, 0.7),
          ]),
          _entry('Not affected', [_dot(kUnaffectedColor, 9, 0.5)]),
          _entry('Selected', [_dot(color, 12, 0.75, ring: kSelectedColor)]),
        ],
      ),
    );
  }

  Widget _entry(String label, List<Widget> dots) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      ...dots,
      Flexible(child: MutedText(label, style: kTextXs)),
    ],
  );

  Widget _dot(Color color, double size, double opacity, {Color? ring}) =>
      Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: ring ?? color,
                spreadRadius: ring == null ? 1 : 2,
              ),
            ],
          ),
        ),
      );
}
