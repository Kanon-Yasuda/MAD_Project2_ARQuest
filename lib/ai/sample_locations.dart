import 'location_metadata.dart';

class SampleLocations {
  static const double centerLatitude = 33.7530;
  static const double centerLongitude = -84.3850;
  static const double radiusMeters = 500.0;

  static const List<LocationMetadata> locations = [
    LocationMetadata(
      locationId: 'L01',
      name: 'Sample Library',
      category: 'library',
      latitude: 33.7532,
      longitude: -84.3851,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L02',
      name: 'Sample Garden',
      category: 'park',
      latitude: 33.7535,
      longitude: -84.3853,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L03',
      name: 'Sample Fountain',
      category: 'landmark',
      latitude: 33.7538,
      longitude: -84.3855,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L04',
      name: 'Sample Plaza',
      category: 'landmark',
      latitude: 33.7541,
      longitude: -84.3857,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L05',
      name: 'Sample Green Space',
      category: 'park',
      latitude: 33.7525,
      longitude: -84.3845,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L06',
      name: 'Sample Study Center',
      category: 'library',
      latitude: 33.7522,
      longitude: -84.3842,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L07',
      name: 'Sample Sculpture',
      category: 'landmark',
      latitude: 33.7519,
      longitude: -84.3840,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L08',
      name: 'Sample Courtyard',
      category: 'park',
      latitude: 33.7530,
      longitude: -84.3865,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L09',
      name: 'Sample Reading Area',
      category: 'library',
      latitude: 33.7545,
      longitude: -84.3840,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
    LocationMetadata(
      locationId: 'L10',
      name: 'Sample Monument',
      category: 'landmark',
      latitude: 33.7515,
      longitude: -84.3860,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),

    // Prohibited location.
    LocationMetadata(
      locationId: 'X01',
      name: 'Restricted Area',
      category: 'restricted',
      latitude: 33.7531,
      longitude: -84.3851,
      isAccessible: true,
      isProhibited: true,
      isVerified: true,
    ),

    // Inaccessible location.
    LocationMetadata(
      locationId: 'X02',
      name: 'Closed Building',
      category: 'building',
      latitude: 33.7532,
      longitude: -84.3852,
      isAccessible: false,
      isProhibited: false,
      isVerified: true,
    ),

    // Unverified location.
    LocationMetadata(
      locationId: 'X03',
      name: 'Unknown Location',
      category: 'landmark',
      latitude: 33.7533,
      longitude: -84.3853,
      isAccessible: true,
      isProhibited: false,
      isVerified: false,
    ),

    // Outside the quest boundary.
    LocationMetadata(
      locationId: 'X04',
      name: 'Distant Location',
      category: 'park',
      latitude: 33.8000,
      longitude: -84.4000,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),

    // Invalid GPS coordinates.
    LocationMetadata(
      locationId: 'X05',
      name: 'Invalid Location',
      category: 'landmark',
      latitude: 100.0,
      longitude: -84.3850,
      isAccessible: true,
      isProhibited: false,
      isVerified: true,
    ),
  ];
}
