import 'package:equatable/equatable.dart';

class Currency extends Equatable {
  final int id;
  final String name;
  final String symbol;
  final bool isActive;

  const Currency({
    required this.id,
    required this.name,
    required this.symbol,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, symbol, isActive];

  Currency copyWith({int? id, String? name, String? symbol, bool? isActive}) =>
      Currency(
        id: id ?? this.id,
        name: name ?? this.name,
        symbol: symbol ?? this.symbol,
        isActive: isActive ?? this.isActive,
      );
}
