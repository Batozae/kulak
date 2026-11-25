/// Entitas pelanggan opsional pada transaksi kasir (02 §2 & §6.11).
class Customer {
  final int id;
  final String name;
  final String phone;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
  });
}
