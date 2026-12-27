/// Public, discoverable shop information. Private owner details live elsewhere in Firestore.
class Shop {
  const Shop(
      {required this.id,
      required this.name,
      required this.city,
      this.photoUrls = const [],
      this.description,
      this.address,
      this.latitude,
      this.longitude,
      this.rating = 0,
      this.reviews = 0});

  final String id;
  final String name;
  final String city;
  final List<String> photoUrls;

  /// Optional public description. Owner contact and other private fields are never mapped here.
  final String? description;
  final String? address;
  final double? latitude;
  final double? longitude;
  final double rating;
  final int reviews;
}
