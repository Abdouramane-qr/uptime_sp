import 'dart:async';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_button.dart';
import '../../jobs/data/job_repository_supabase.dart';
import '../../jobs/domain/job_item.dart';
import '../../presence/data/presence_repository_supabase.dart';
import '../../tracking/data/tracking_repository_supabase.dart';

class InProgressScreen extends StatefulWidget {
  const InProgressScreen({super.key});

  @override
  State<InProgressScreen> createState() => _InProgressScreenState();
}

class _InProgressScreenState extends State<InProgressScreen> {
  GoogleMapController? _map;
  final _jobRepo = JobRepositorySupabase();
  final _presenceRepo = PresenceRepositorySupabase();
  final _trackingRepo = TrackingRepositorySupabase();

  // ✅ At this step: customer + SP = same position (we show ONE marker)
  LatLng? _me; // joint position (SP + customer)

  StreamSubscription<Position>? _posSub;

  bool _permissionOk = false;
  bool _tracking = true;
  String? _jobId;
  bool _promotedToInProgress = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _map?.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final ok = await _ensurePermission();
    if (!mounted) return;
    setState(() => _permissionOk = ok);
    if (!ok) return;

    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    if (!mounted) return;
    _updatePosition(p);

    _posSub?.cancel();
    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    ).listen((pos) => _updatePosition(pos));
  }

  void _updatePosition(Position pos) {
    final next = LatLng(pos.latitude, pos.longitude);
    setState(() => _me = next);

    if (_tracking) {
      _map?.animateCamera(CameraUpdate.newLatLng(next));
    }

    _presenceRepo.updatePresence(
      lat: pos.latitude,
      lng: pos.longitude,
      isAvailable: false,
    );
    final jobId = _jobId;
    if (jobId != null) {
      _trackingRepo.pushProviderLocation(
        requestId: jobId,
        lat: pos.latitude,
        lng: pos.longitude,
        heading: pos.heading,
        speed: pos.speed,
      ).catchError((_) {
        // Keep the mission flow alive even if a tracking insert fails.
      });
    }
  }

  Future<void> _ensureInProgress(JobItem job) async {
    if (_promotedToInProgress || job.status != 'arrived') return;
    _promotedToInProgress = true;
    try {
      await _jobRepo.updateStatus(job.id, 'in_progress');
    } catch (_) {
      _promotedToInProgress = false;
    }
  }

  Future<bool> _ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) return false;
    if (perm == LocationPermission.deniedForever) return false;
    return true;
  }

  void _toggleTracking() => setState(() => _tracking = !_tracking);

  Set<Marker> _markers(JobItem job) {
    final markers = <Marker>{};

    // destination marker
    if (job.destinationLat != null && job.destinationLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('dest'),
          position: LatLng(job.destinationLat!, job.destinationLng!),
          infoWindow: const InfoWindow(title: 'Destination'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      );
    }

    // ✅ single marker (SP + Customer)
    if (_me != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('together'),
          position: _me!,
          infoWindow: const InfoWindow(title: 'You + Customer'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final jobId = ModalRoute.of(context)!.settings.arguments as String;
    _jobId ??= jobId;

    return StreamBuilder<JobItem?>(
      stream: _jobRepo.watchJob(jobId),
      builder: (context, snapshot) {
        final job = snapshot.data;
        if (job == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (job.status == 'arrived') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _ensureInProgress(job);
          });
        }

        final hasMe = _me != null;
        final destLatLng = LatLng(job.destinationLat ?? 0, job.destinationLng ?? 0);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(context),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              children: [
                _buildHeroCard(),
                const SizedBox(height: 12),
                _buildMapCard(hasMe, destLatLng, job),
                const SizedBox(height: 12),
                AppButton(
                  text: 'Finish job',
                  onTap: () async {
                    await _jobRepo.updateStatus(job.id, 'completed');
                    if (!context.mounted) return;
                    Navigator.of(context).pushNamed(
                      AppRoutes.jobComplete,
                      arguments: job.id,
                    );
                  },
                  icon: const Icon(Iconsax.tick_circle, color: Colors.black),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(74),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Ink(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(Iconsax.arrow_left_2, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Service in progress',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 42),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard() {
    return _glassCard(
      child: Row(
        children: [
          Container(
            height: 52, width: 52,
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(18)),
            child: const Icon(Iconsax.truck_fast, color: AppColors.textPrimary, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Customer onboard', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary)),
                SizedBox(height: 6),
                Text('Heading to the destination… live tracking enabled', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ],
            ),
          ),
          InkWell(
            onTap: _toggleTracking,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFFE5E7EB))),
              child: const Row(children: [Icon(Iconsax.gps, size: 16), SizedBox(width: 6), Text('Tracking', style: TextStyle(fontWeight: FontWeight.w900))]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapCard(bool hasMe, LatLng destLatLng, JobItem job) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 22, offset: const Offset(0, 14)),
            ],
          ),
          child: Stack(
            children: [
              if (!_permissionOk)
                _PermissionBlock(onRetry: _initLocation)
              else
                GoogleMap(
                  initialCameraPosition: CameraPosition(target: hasMe ? _me! : destLatLng, zoom: 13.8),
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  compassEnabled: true,
                  zoomControlsEnabled: false,
                  markers: _markers(job),
                  onMapCreated: (c) => _map = c,
                ),
              Positioned(left: 12, top: 12, child: _chip(icon: Iconsax.user_add, text: 'You + customer')),
              Positioned(left: 12, top: 56, child: _chip(icon: Iconsax.location, text: 'Destination')),
              Positioned(
                right: 12, bottom: 12,
                child: Column(
                  children: [
                    _MapIconBtn(icon: _tracking ? Iconsax.gps : Iconsax.gps_slash, onTap: _toggleTracking),
                    const SizedBox(height: 10),
                    _MapIconBtn(icon: Iconsax.gps, onTap: hasMe ? () => _map?.animateCamera(CameraUpdate.newLatLng(_me!)) : null),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFFE5E7EB))),
      child: Row(children: [Icon(icon, size: 16, color: AppColors.textPrimary), const SizedBox(width: 6), Text(text, style: const TextStyle(fontWeight: FontWeight.w900))]),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 22, offset: const Offset(0, 14))]),
      child: child,
    );
  }
}

class _MapIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _MapIconBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 48, width: 48,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 12))]),
        child: Icon(icon, color: AppColors.textPrimary),
      ),
    );
  }
}

class _PermissionBlock extends StatelessWidget {
  final VoidCallback onRetry;
  const _PermissionBlock({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white, padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 58, width: 58,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(20)),
              child: const Icon(Iconsax.gps_slash, size: 26),
            ),
            const SizedBox(height: 12),
            const Text("Location required", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 6),
            const Text("Turn on GPS and allow location access to display the map.", textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
              child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}
