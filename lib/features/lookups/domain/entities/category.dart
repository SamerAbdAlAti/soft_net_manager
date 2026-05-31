import 'package:equatable/equatable.dart';

class Category extends Equatable {
  final int id;
  final String name;
  final bool isActive;

  const Category({required this.id, required this.name, this.isActive = true});

  @override
  List<Object?> get props => [id, name, isActive];

  Category copyWith({int? id, String? name, bool? isActive}) => Category(
        id: id ?? this.id,
        name: name ?? this.name,
        isActive: isActive ?? this.isActive,
      );
}
