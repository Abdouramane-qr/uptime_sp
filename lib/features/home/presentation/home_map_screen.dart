import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:iconsax/iconsax.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/supabase_service.dart';
import '../../jobs/presentation/job_history_screen.dart';
import '../../profile/presentation/my_profile_screen.dart';
import 'incoming_request_sheet.dart';
import '../../presence/data/presence_repository_supabase.dart';
import '../../jobs/data/job_repository_supabase.dart';
import '../../jobs/domain/job_item.dart';
import '../../drivers/presentation/drivers_crud_view.dart';

final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.light);

class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({super.key});

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  int _tab = 0;
  bool _online = true;
  final _jobRepo = JobRepositorySupabase();
  StreamSubscription? _jobsSub;
  List<JobItem> _availableJobs = [];
  String? _lastShownJobId;

  @override
  void initState() {
    super.initState();
    _loadInitialJobs();
    _jobsSub = _jobRepo.watchAvailableJobs().listen((jobs) {
      if (mounted) {
        debugPrint('[Map] Realtime update: ${jobs.length} jobs received');
        setState(() {
          _availableJobs = jobs;
        });
        
        final pendingJobs = jobs.where((j) => j.status == 'pending').toList();
        if (_online && pendingJobs.isNotEmpty && _tab == 0) {
          final topJob = pendingJobs.first;
          if (topJob.id != _lastShownJobId) {
            _lastShownJobId = topJob.id;
            _openIncomingRequest(topJob);
          }
        }
      }
    });
  }

  Future<void> _loadInitialJobs() async {
    try {
      final initial = await _jobRepo.fetchActiveJobs();
      debugPrint('[Map] Initial load: ${initial.length} jobs');
      if (mounted) {
        setState(() {
          _availableJobs = initial;
        });
      }
    } catch (e) {
      debugPrint('[Map] Initial fetch failed: $e');
    }
  }

  void _openIncomingRequest(JobItem job) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return IncomingRequestSheet(
          job: job,
          onAccept: () async {
            try {
              await _jobRepo.acceptJob(job.id);
              if (!mounted) return;
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.jobDetail, arguments: job.id);
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur acceptation: $e')));
            }
          },
          onDecline: () => Navigator.pop(context),
        );
      },
    );
  }

  void _toggleTheme() {
    appThemeMode.value =
        appThemeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  @override
  void dispose() {
    _jobsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _MapTab(
        online: _online,
        onToggleOnline: () => setState(() => _online = !_online),
        availableJobs: _availableJobs,
      ),
      const JobHistoryScreen(),
      const DriversCrudView(),
      const MyProfileScreen(),
    ];

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;

        return Scaffold(
          backgroundColor: AppColors.background,
          extendBody: true,
          extendBodyBehindAppBar: true,
          body: Stack(
            children: [
              if (_tab == 0) pages[_tab] else Padding(padding: const EdgeInsets.fromLTRB(16, 86, 16, 16), child: pages[_tab]),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: _FloatingTopBar(
                    tab: _tab,
                    online: _online,
                    isDark: isDark,
                    onToggleTheme: _toggleTheme,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _ModernBottomNavWhite(
            index: _tab,
            onChange: (i) => setState(() => _tab = i),
          ),
        );
      },
    );
  }
}

class _FloatingTopBar extends StatelessWidget {
  final int tab;
  final bool online;
  final bool isDark;
  final VoidCallback onToggleTheme;
  const _FloatingTopBar({required this.tab, required this.online, required this.isDark, required this.onToggleTheme});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .04), blurRadius: 18, offset: const Offset(0, 10))],
        ),
        child: Row(
          children: [
            Image.asset('assets/logo.png', height: 34, width: 34, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Iconsax.car, size: 34)),
            const SizedBox(width: 10),
            if (tab == 0) Container(height: 12, width: 12, decoration: BoxDecoration(color: online ? AppColors.success : AppColors.danger, shape: BoxShape.circle)),
            const Spacer(),
            _TopIcon(icon: isDark ? Iconsax.sun_1 : Iconsax.moon, onTap: onToggleTheme),
            const SizedBox(width: 10),
            _TopIcon(icon: Iconsax.notification, onTap: () => Navigator.pushNamed(context, AppRoutes.notifications)),
            const SizedBox(width: 10),
            _TopIcon(icon: Iconsax.setting_2, onTap: () => Navigator.pushNamed(context, AppRoutes.settings)),
          ],
        ),
      ),
    );
  }
}

class _MapTab extends StatefulWidget {
  final bool online;
  final VoidCallback onToggleOnline;
  final List<JobItem> availableJobs;
  const _MapTab({
    required this.online,
    required this.onToggleOnline,
    required this.availableJobs,
  });
  @override
  State<_MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<_MapTab> {
  GoogleMapController? _map;
  final _presenceRepo = PresenceRepositorySupabase();
  LatLng? _center;
  LatLng? _providerPos;
  final Set<Marker> _markers = {};
  BitmapDescriptor? _requestIcon;
  BitmapDescriptor? _providerIcon;
  StreamSubscription<Position>? _posSub;
  bool _locReady = false;

  @override
  void initState() {
    super.initState();
    _initMarkers();
    _initRealtimeLocation();
  }

  Future<void> _initRealtimeLocation() async {
    final perm = await Permission.locationWhenInUse.request();
    if (!perm.isGranted) return;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;
    final first = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    _applyPosition(first, moveCamera: true);
    const settings = LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 5);
    _posSub?.cancel();
    _posSub = Geolocator.getPositionStream(locationSettings: settings).listen((pos) => _applyPosition(pos, moveCamera: false));
  }

  void _applyPosition(Position pos, {required bool moveCamera}) {
    if (!mounted) return;
    final me = LatLng(pos.latitude, pos.longitude);
    setState(() {
      _providerPos = me;
      _center ??= me;
      _locReady = true;
    });
    _refreshMarkers();
    if (widget.online) {
      _presenceRepo.updatePresence(lat: pos.latitude, lng: pos.longitude, isAvailable: true);
    }
    if (moveCamera) {
      _map?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(target: me, zoom: 16.0)));
    }
  }

  Future<void> _initMarkers() async {
    try {
      _providerIcon = await _bitmapDescriptorFromIconsax(icon: Iconsax.user, size: 120, bgColor: AppColors.success, iconColor: Colors.black, ringColor: Colors.white);
      _requestIcon = await _bitmapDescriptorFromIconsax(icon: Iconsax.truck_fast, size: 120, bgColor: AppColors.primary, iconColor: Colors.black, ringColor: Colors.white);
    } catch (e) {
      debugPrint('[Map] Error loading icons: $e');
    }
    _refreshMarkers();
  }

  void _refreshMarkers() {
    if (!mounted) return;
    final online = widget.online;
    final currentUserId = SupabaseService.client.auth.currentUser?.id;

    setState(() {
      _markers.clear();
      
      // Ma position
      if (_providerPos != null) {
        _markers.add(Marker(
          markerId: const MarkerId('provider_me'),
          position: _providerPos!,
          icon: _providerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          anchor: const Offset(0.5, 0.5)
        ));
      }
      
      // Missions réelles
      if (online) {
        for (final job in widget.availableJobs) {
          final lat = job.pickupLat;
          final lng = job.pickupLng;
          
          if (lat != null && lng != null && lat != 0 && lng != 0) {
            final isMine = job.assignedProviderId == currentUserId;
            _markers.add(Marker(
              markerId: MarkerId('job_${job.id}'),
              position: LatLng(lat, lng),
              icon: _requestIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              alpha: isMine ? 1.0 : 0.8,
              anchor: const Offset(0.5, 0.5),
              onTap: () => _openJobDetails(job),
            ));
          }
        }
      }
    });
  }

  void _openJobDetails(JobItem job) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => IncomingRequestSheet(
        job: job,
        onAccept: () async {
          try {
            await JobRepositorySupabase().acceptJob(job.id);
            if (!mounted) return;
            Navigator.pop(context);
            Navigator.pushNamed(context, AppRoutes.jobDetail, arguments: job.id);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
          }
        },
        onDecline: () => Navigator.pop(context),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _MapTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.online != widget.online || oldWidget.availableJobs != widget.availableJobs) {
      _refreshMarkers();
      if (oldWidget.online != widget.online) {
        if (!widget.online) {
          _presenceRepo.setOffline();
        } else if (_providerPos != null) {
          _presenceRepo.updatePresence(lat: _providerPos!.latitude, lng: _providerPos!.longitude, isAvailable: true);
        }
      }
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _map?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.online;
    return Stack(
      children: [
        Positioned.fill(child: GoogleMap(initialCameraPosition: CameraPosition(target: _center ?? const LatLng(12.3714, -1.5197), zoom: 13.5), onMapCreated: (c) => _map = c, myLocationEnabled: true, myLocationButtonEnabled: false, zoomControlsEnabled: false, compassEnabled: false, mapToolbarEnabled: false, markers: _markers)),
        Positioned(left: 16, right: 16, top: 104, child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 12))]), child: Row(children: [Container(height: 36, width: 36, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Icon(online ? Iconsax.activity : Iconsax.close_circle, color: AppColors.textPrimary, size: 20)), const SizedBox(width: 10), Expanded(child: Text(online ? 'Available' : 'Offline', style: const TextStyle(fontWeight: FontWeight.w900))), Switch(value: online, onChanged: (_) => widget.onToggleOnline(), activeThumbColor: AppColors.primary)]))),
        if (!_locReady) Positioned(left: 16, right: 16, bottom: 110, child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E7EB))), child: const Row(children: [SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 10), Text("Récupération de la position...")]))),
        Positioned(right: 16, top: MediaQuery.of(context).size.height * 0.45, child: Column(children: [_MapIconBtn(icon: Iconsax.location, onTap: () { final target = _providerPos ?? _center ?? const LatLng(12.3714, -1.5197); _map?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(target: target, zoom: 13.5))); }), const SizedBox(height: 10), _MapIconBtn(icon: Iconsax.user, bg: AppColors.success, fg: Colors.black, onTap: () { if (_providerPos == null) return; _map?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(target: _providerPos!, zoom: 17.0))); })]))
      ],
    );
  }
}

Future<BitmapDescriptor> _bitmapDescriptorFromIconsax({required IconData icon, required double size, required Color bgColor, required Color iconColor, required Color ringColor}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final double s = size;
  final Offset c = Offset(s / 2, s / 2);
  final paintBg = Paint()..color = bgColor;
  canvas.drawCircle(c, s * 0.34, paintBg);
  final paintRing = Paint()..color = ringColor..style = PaintingStyle.stroke..strokeWidth = s * 0.06;
  canvas.drawCircle(c, s * 0.34, paintRing);
  final textPainter = TextPainter(textDirection: TextDirection.ltr, textAlign: TextAlign.center);
  final String char = String.fromCharCode(icon.codePoint);
  textPainter.text = TextSpan(text: char, style: TextStyle(fontSize: s * 0.34, fontFamily: icon.fontFamily, package: icon.fontPackage, color: iconColor, height: 1.0, fontWeight: FontWeight.w700));
  textPainter.layout();
  final Offset iconOffset = Offset(c.dx - textPainter.width / 2, c.dy - textPainter.height / 2);
  textPainter.paint(canvas, iconOffset);
  final picture = recorder.endRecording();
  final img = await picture.toImage(s.toInt(), s.toInt());
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  final Uint8List bytes = byteData!.buffer.asUint8List();
  return BitmapDescriptor.bytes(bytes);
}

class _TopIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _TopIcon({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14), child: Ink(height: 40, width: 40, decoration: BoxDecoration(color: Colors.transparent, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE5E7EB))), child: Icon(icon, color: AppColors.textPrimary, size: 20))));
  }
}

class _MapIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  const _MapIconBtn({required this.icon, required this.onTap, this.bg = Colors.white, this.fg = AppColors.textPrimary});
  @override
  Widget build(BuildContext context) {
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Ink(height: 44, width: 44, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 16, offset: const Offset(0, 10))]), child: Icon(icon, color: fg, size: 20))));
  }
}

class _ModernBottomNavWhite extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChange;
  const _ModernBottomNavWhite({required this.index, required this.onChange});
  @override
  Widget build(BuildContext context) {
    final items = <_NavItem>[const _NavItem(label: 'Map', icon: Iconsax.map_1), const _NavItem(label: 'Jobs', icon: Iconsax.receipt_2), const _NavItem(label: 'Drivers', icon: Iconsax.profile_2user), const _NavItem(label: 'Profile', icon: Iconsax.user)];
    final w = MediaQuery.of(context).size.width;
    final maxWidth = w > 420 ? 400.0 : w;
    return SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 6), child: Align(alignment: Alignment.bottomCenter, child: SizedBox(width: maxWidth, child: Container(height: 58, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 22, offset: const Offset(0, 14))]), child: Row(children: List.generate(items.length, (i) { final it = items[i]; final selected = i == index; return Expanded(child: InkWell(onTap: () => onChange(i), borderRadius: BorderRadius.circular(18), child: Center(child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [AnimatedContainer(duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic, height: 36, width: 52, alignment: Alignment.center, decoration: BoxDecoration(color: selected ? AppColors.primary.withValues(alpha: .14) : Colors.transparent, borderRadius: BorderRadius.circular(16)), child: Icon(it.icon, size: 21, color: selected ? AppColors.textPrimary : AppColors.textSecondary)), const SizedBox(height: 2), Text(it.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, height: 1.0, fontWeight: selected ? FontWeight.w900 : FontWeight.w700, color: selected ? AppColors.textPrimary : AppColors.textSecondary))])))); })))))));
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem({required this.label, required this.icon});
}
