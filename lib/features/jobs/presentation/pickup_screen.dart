import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:iconsax/iconsax.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_button.dart';
import '../../jobs/data/job_repository_supabase.dart';
import '../../jobs/domain/job_item.dart';
import '../../tracking/data/tracking_repository_supabase.dart';

class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key});

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  final _jobRepo = JobRepositorySupabase();
  JobItem? _job;
  bool _loading = true;
  StreamSubscription? _sub;
  StreamSubscription<Position>? _posSub;
  final _trackingRepo = TrackingRepositorySupabase();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_job == null) {
      final jobId = ModalRoute.of(context)!.settings.arguments as String;
      _init(jobId);
    }
  }

  Future<void> _init(String jobId) async {
    final initial = await _jobRepo.fetchJob(jobId);
    if (mounted) {
      setState(() {
        _job = initial;
        _loading = false;
      });
    }

    _sub = _jobRepo.watchJob(jobId).listen((updated) {
      if (mounted && updated != null) {
        setState(() => _job = updated);
      }
    });

    _initGPS();
  }

  Future<void> _initGPS() async {
    final pos = await Geolocator.getCurrentPosition();
    _applyPosition(pos);

    _posSub?.cancel();
    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    ).listen(_applyPosition);
  }

  Future<void> _pushTrackingPoint(Position pos) async {
    if (_job == null) return;
    try {
      await _trackingRepo.pushProviderLocation(
        requestId: _job!.id,
        lat: pos.latitude,
        lng: pos.longitude,
        heading: pos.heading,
        speed: pos.speed,
      );
    } catch (_) {
      // RLS / transient network failures should not break the pickup screen.
    }
  }

  void _applyPosition(Position pos) {
    _pushTrackingPoint(pos);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _posSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_job == null) return const Scaffold(body: Center(child: Text('Mission introuvable')));

    final dest = LatLng(_job!.pickupLat ?? 0, _job!.pickupLng ?? 0);

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: dest, zoom: 15),
            myLocationEnabled: true,
            markers: {
              Marker(
                markerId: const MarkerId('dest'),
                position: dest,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              ),
            },
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _infoCard(),
                  const Spacer(),
                  AppButton(
                    text: 'Je suis arrivé sur place',
                    onTap: () async {
                      await _jobRepo.updateStatus(_job!.id, 'arrived');
                      if (!context.mounted) return;
                      Navigator.of(context).pushReplacementNamed(
                        AppRoutes.inProgress,
                        arguments: _job!.id,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Row(
        children: [
          const Icon(Iconsax.location, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Approche Client', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(_job?.breakdownDetails ?? 'En attente de détails...', maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
