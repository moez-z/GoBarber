class Service {
  const Service({
    required this.id,
    required this.name,
    required this.minutes,
    required this.priceMillimes,
    this.desc = '',
    this.shopId = '',
    this.active = true,
  });
  final String id, name, desc;
  final int minutes;

  /// Price in millimes (1 TND = 1000 millimes).
  final int priceMillimes;

  /// Tenant id for this service. Empty only for legacy in-memory demo records.
  final String shopId;
  final bool active;
}
