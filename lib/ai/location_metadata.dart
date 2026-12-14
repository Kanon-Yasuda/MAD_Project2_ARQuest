class LocationMetadata {
  final String locationId;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final bool isAccessible;
  final bool isProhibited;
  final bool isVerified;

  const LocationMetadata({
    required this.locationId,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.isAccessible = false,
    this.isProhibited = true,
    this.isVerified = false,
  });

  // Check whether this location can be used.
  bool get isAllowed {
    return isAccessible &&
        !isProhibited &&
        isVerified &&
        latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }
}
