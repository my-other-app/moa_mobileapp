import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:finnet/features/discover/domain/entities/discover_where.dart';

/// The phone's own place, for X9's "Use my current location".
///
/// While the app is in use only, and asked for only when that row is
/// tapped (owner, 11 Dec): never at launch, never in the background.
abstract class DeviceLocation {
  /// The phone's place, rounded to about a kilometre; null when location is off,
  /// the person says no (now or before), or no fix comes in time.
  Future<DiscoverPoint?> current();
}

class GeolocatorDeviceLocation implements DeviceLocation {
  const GeolocatorDeviceLocation();

  @override
  Future<DiscoverPoint?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
        return null;
      }
      final last = await Geolocator.getLastKnownPosition();
      final p = last != null && DateTime.now().difference(last.timestamp) < const Duration(minutes: 10)
          ? last
          : await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.low,
                timeLimit: Duration(seconds: 10),
              ),
            );
      return (lat: _coarse(p.latitude), lng: _coarse(p.longitude));
    } catch (e) {
      debugPrint('DeviceLocation: no fix: $e');
      return null;
    }
  }
}

/// Two decimals, about a kilometre: what leaves the phone is a rough place
/// (the store declarations say coarse location only).
double _coarse(double v) => (v * 100).round() / 100;

final deviceLocationProvider = Provider<DeviceLocation>((ref) => const GeolocatorDeviceLocation());
