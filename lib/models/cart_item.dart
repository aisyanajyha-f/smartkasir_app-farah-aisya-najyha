// Model representasi item dalam keranjang belanja kasir POS SmartKasir
import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({
    required this.produk,
    this.kuantiti = 1,
  });

  // SESUAIKAN JIKA BERBEDA: pastikan nama getter/field harga jual & stok sama dengan Produk
  double get subtotal => produk.hargaJual * kuantiti;

  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}