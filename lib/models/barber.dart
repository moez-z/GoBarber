class Barber {
  const Barber({
    required this.id,
    required this.userId,
    required this.name,
    required this.specialty,
    required this.shop,
    this.shopId = '',
    this.email = '',
    this.photoUrl,
    this.active = true,
    this.rating = 5.0,
    this.reviews = 0,
    this.open = 9,
    this.close = 19,
  });
  final String id, userId, name, specialty, shop;
  final String? photoUrl;

  /// Tenant id for this barber. Empty only for legacy in-memory demo records.
  final String shopId;

  /// Invitation email used to associate an accepted employee with this barber profile.
  final String email;
  final bool active;
  final double rating;
  final int reviews;

  /// Opening and closing hour (24h).
  final int open, close;
}
