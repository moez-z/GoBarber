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
    this.shopOpenMinutes = 9 * 60,
    this.shopCloseMinutes = 19 * 60,
    this.dayOff = 0,
    this.shopDayOff = 0,
    this.shopWideDayOff = true,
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

  final int shopOpenMinutes, shopCloseMinutes;

  /// Recurring day off: DateTime weekday (Monday = 1), or 0 for none.
  final int dayOff;

  /// Shop-wide schedule copied from the owning shop when the catalog is loaded.
  final int shopDayOff;
  final bool shopWideDayOff;
}
