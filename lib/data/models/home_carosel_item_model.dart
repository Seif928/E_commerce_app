import 'package:e_commerce_app/domain/entities/carousel_item.dart';

class HomeCarouselItemModel extends CarouselItem {
  const HomeCarouselItemModel({
    required super.id,
    required super.imgUrl,
  });

  Map<String, dynamic> toMap() {
    final result = <String, dynamic>{};

    result.addAll({'id': id});
    result.addAll({'imgUrl': imgUrl});

    return result;
  }

  factory HomeCarouselItemModel.fromMap(Map<String, dynamic> map) {
    return HomeCarouselItemModel(
      id: map['id'] ?? '',
      imgUrl: map['imgUrl'] ?? '',
    );
  }
}