import 'package:objectbox/objectbox.dart';

@Entity()
class CurrencyOb {
  @Id()
  int id;
  String name;
  String symbol;
  bool isActive;

  CurrencyOb({
    this.id = 0,
    required this.name,
    required this.symbol,
    this.isActive = true,
  });
}
