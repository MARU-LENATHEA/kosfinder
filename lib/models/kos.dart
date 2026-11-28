/// Model data properti kos yang dipetakan dari tabel `public.kos`.
class Kos {
  const Kos({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.area,
    required this.address,
    required this.category,
    required this.pricePerMonth,
    required this.availableRooms,
    required this.facilities,
    required this.description,
    required this.whatsappNumber,
    required this.gmapsUrl,
    required this.photoUrl,
  });

  final String id;
  final String ownerId;
  final String name;
  final String area;
  final String address;
  final String category;
  final int pricePerMonth;
  final int availableRooms;
  final List<String> facilities;
  final String description;
  final String whatsappNumber;
  final String gmapsUrl;
  final String photoUrl;

  bool get isFull => availableRooms <= 0;

  factory Kos.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final parsedFacilities = rawFacilities is List
        ? rawFacilities.map((item) => item.toString()).toList()
        : <String>[];

    return Kos(
      id: (json['id'] ?? '').toString(),
      ownerId: (json['owner_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      area: (json['area'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      pricePerMonth: (json['price_per_month'] as num?)?.toInt() ?? 0,
      availableRooms: (json['available_rooms'] as num?)?.toInt() ?? 0,
      facilities: parsedFacilities,
      description: (json['description'] ?? '').toString(),
      whatsappNumber: (json['whatsapp_number'] ?? '').toString(),
      gmapsUrl: (json['gmaps_url'] ?? '').toString(),
      photoUrl: (json['photo_url'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'area': area,
      'address': address,
      'category': category,
      'price_per_month': pricePerMonth,
      'available_rooms': availableRooms,
      'facilities': facilities,
      'description': description,
      'whatsapp_number': whatsappNumber,
      'gmaps_url': gmapsUrl,
      'photo_url': photoUrl,
    };
  }
}
