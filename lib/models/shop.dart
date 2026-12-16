/// Public, discoverable shop information. Private owner details live elsewhere in Firestore.
class Shop {
  const Shop(
      {required this.id,
      required this.name,
      required this.city,
      this.description});

  final String id;
  final String name;
  final String city;

  /// Optional public description. Owner contact and other private fields are never mapped here.
  final String? description;
}
