enum PortfolioCategory { fade, beard, cut }

/// One public photo of a barber's work.
class PortfolioPhoto {
  const PortfolioPhoto({
    required this.id,
    required this.imageUrl,
    required this.title,
    required this.category,
    required this.createdAt,
    this.minutes,
  });
  final String id, imageUrl, title;
  final PortfolioCategory category;
  final DateTime createdAt;
  final int? minutes;
}
