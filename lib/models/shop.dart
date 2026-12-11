/// Public, discoverable shop information. Private owner details live elsewhere in Firestore.
class Shop {
  const Shop({required this.id, required this.name, required this.city});

  final String id;
  final String name;
  final String city;
}
