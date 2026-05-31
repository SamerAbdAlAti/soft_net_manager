import 'package:equatable/equatable.dart';

class Account extends Equatable {
  final int id;
  final String name;
  final bool isActive;

  const Account({required this.id, required this.name, this.isActive = true});

  @override
  List<Object?> get props => [id, name, isActive];

  Account copyWith({int? id, String? name, bool? isActive}) => Account(
        id: id ?? this.id,
        name: name ?? this.name,
        isActive: isActive ?? this.isActive,
      );
}
