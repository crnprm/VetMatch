/// `users/{uid}/private/contact`. Seen by the owner, and by the other side
/// once a match request between them is accepted.
class Contact {
  const Contact({required this.uid, required this.phone, this.address});

  final String uid;
  final String phone;

  /// Street address; optional.
  final String? address;

  factory Contact.fromMap(String uid, Map<String, dynamic> map) => Contact(
        uid: uid,
        phone: map['phone'] as String,
        address: map['address'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'phone': phone,
        if (address != null) 'address': address,
      };
}
