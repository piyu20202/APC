import 'package:flutter/foundation.dart';

class HomepageModel {
  final List<Partner> partners;
  final List<Service> services;
  final List<Slider> sliders;
  final List<Banner> allBanners;
  final List<Category> categories;
  final List<LatestProduct> latestProducts;

  HomepageModel({
    required this.partners,
    required this.services,
    required this.sliders,
    required this.allBanners,
    required this.categories,
    required this.latestProducts,
  });

  factory HomepageModel.fromJson(Map<String, dynamic> json) {
    return HomepageModel(
      partners:
          (json['partners'] as List<dynamic>?)
              ?.map((item) => Partner.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      services:
          (json['services'] as List<dynamic>?)
              ?.map((item) => Service.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      sliders:
          (json['sliders'] as List<dynamic>?)
              ?.map((item) => Slider.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      allBanners:
          (json['all_banners'] as List<dynamic>?)
              ?.map((item) => Banner.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      categories:
          (json['categories'] as List<dynamic>?)
              ?.where((item) => item != null) // Filter out null items
              .map((item) {
                try {
                  if (item is! Map<String, dynamic>) {
                    debugPrint(
                      'Category item is not a Map: ${item.runtimeType}',
                    );
                    return null;
                  }
                  return Category.fromJson(item);
                } catch (e) {
                  debugPrint('Error parsing category: $e');
                  return null;
                }
              })
              .whereType<Category>()
              .toList() ??
          [],
      latestProducts:
          (json['latest_products'] as List<dynamic>?)
              ?.where((item) => item != null)
              .map((item) {
                try {
                  if (item is! Map<String, dynamic>) return null;
                  return LatestProduct.fromJson(item);
                } catch (e) {
                  debugPrint('Error parsing latest product: $e');
                  return null;
                }
              })
              .whereType<LatestProduct>()
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'partners': partners.map((partner) => partner.toJson()).toList(),
      'services': services.map((service) => service.toJson()).toList(),
      'sliders': sliders.map((slider) => slider.toJson()).toList(),
      'all_banners': allBanners.map((banner) => banner.toJson()).toList(),
      'categories': categories.map((category) => category.toJson()).toList(),
      'latest_products': latestProducts.map((p) => p.toJson()).toList(),
    };
  }
}

class Partner {
  final int id;
  final String photo;

  Partner({required this.id, required this.photo});

  factory Partner.fromJson(Map<String, dynamic> json) {
    return Partner(
      id: json['id'] as int? ?? 0,
      photo: json['photo'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'photo': photo};
  }
}

class Service {
  final int id;
  final String title;
  final String photo;

  Service({required this.id, required this.title, required this.photo});

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      photo: json['photo'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'title': title, 'photo': photo};
  }
}

class Slider {
  final int id;
  final String photo;
  final String? link;
  final String? title;

  Slider({required this.id, required this.photo, this.link, this.title});

  factory Slider.fromJson(Map<String, dynamic> json) {
    return Slider(
      id: json['id'] as int? ?? 0,
      photo: json['photo'] as String? ?? '',
      link: json['link'] as String?,
      title: json['title'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'photo': photo, 'link': link, 'title': title};
  }
}

class Banner {
  final int id;
  final String photo;
  final String? link;
  final String? title;

  Banner({required this.id, required this.photo, this.link, this.title});

  factory Banner.fromJson(Map<String, dynamic> json) {
    return Banner(
      id: json['id'] as int? ?? 0,
      photo: json['photo'] as String? ?? '',
      link: json['link'] as String?,
      title: json['b_title'] as String? ?? json['title'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'photo': photo, 'link': link, 'title': title};
  }
}

class Category {
  final int id;
  final String name;
  final String? image;
  final String? photo;
  final String pageOpen;
  final String? slug;
  final String? categorySlugUrl;
  final List<SubCategory>? subcategories;
  final int displayOrder;

  Category({
    required this.id,
    required this.name,
    this.image,
    this.photo,
    this.pageOpen = '',
    this.slug,
    this.categorySlugUrl,
    this.subcategories,
    this.displayOrder = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    try {
      return Category(
        id: json['id'] is int
            ? json['id']
            : (json['id'] != null
                  ? int.tryParse(json['id'].toString()) ?? 0
                  : 0),
        name: json['name'] is String
            ? json['name']
            : json['name']?.toString() ?? '',
        image: json['image'] is String
            ? json['image']
            : json['image']?.toString(),
        photo: json['photo'] is String
            ? json['photo']
            : json['photo']?.toString(),
        pageOpen: json['page_open'] is String
            ? json['page_open'] as String
            : json['page_open']?.toString() ?? '',
        slug: json['slug']?.toString(),
        categorySlugUrl: json['category_slug_url']?.toString(),
        displayOrder: json['display_order'] is int
            ? json['display_order'] as int
            : int.tryParse(json['display_order']?.toString() ?? '') ??
                  int.tryParse(json['displayOrder']?.toString() ?? '') ??
                  0,
        subcategories: json['subcategories'] != null
            ? (json['subcategories'] as List<dynamic>)
                  .map(
                    (item) =>
                        SubCategory.fromJson(item as Map<String, dynamic>),
                  )
                  .toList()
            : null,
      );
    } catch (e) {
      // Return a default category if parsing fails
      return Category(
        id: 0,
        name: 'Unknown Category',
        image: null,
        photo: null,
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'photo': photo,
      'page_open': pageOpen,
      'slug': slug,
      'category_slug_url': categorySlugUrl,
      'display_order': displayOrder,
      'subcategories': subcategories?.map((s) => s.toJson()).toList(),
    };
  }

  bool get hasSubcategories =>
      subcategories != null && subcategories!.isNotEmpty;
}

class SubCategory {
  final int id;
  final String name;
  final String? image;
  final int? categoryId;
  final String? slug;
  final List<ChildCategory>? childcategories;

  SubCategory({
    required this.id,
    required this.name,
    this.image,
    this.categoryId,
    this.slug,
    this.childcategories,
  });

  factory SubCategory.fromJson(Map<String, dynamic> json) {
    try {
      return SubCategory(
        id: json['id'] is int
            ? json['id']
            : (json['id'] != null
                  ? int.tryParse(json['id'].toString()) ?? 0
                  : 0),
        name: json['name'] is String
            ? json['name']
            : json['name']?.toString() ?? '',
        image: json['image'] is String
            ? json['image']
            : json['image']?.toString(),
        categoryId: json['category_id'] != null
            ? (json['category_id'] is int
                  ? json['category_id']
                  : int.tryParse(json['category_id'].toString()))
            : null,
        slug: json['slug']?.toString(),
        childcategories: json['childcategories'] != null
            ? (json['childcategories'] as List<dynamic>)
                  .map(
                    (item) =>
                        ChildCategory.fromJson(item as Map<String, dynamic>),
                  )
                  .toList()
            : null,
      );
    } catch (e) {
      return SubCategory(id: 0, name: 'Unknown SubCategory', image: null);
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'category_id': categoryId,
      'slug': slug,
      'childcategories': childcategories?.map((c) => c.toJson()).toList(),
    };
  }

  bool get hasChildcategories =>
      childcategories != null && childcategories!.isNotEmpty;
}

class ChildCategory {
  final int id;
  final String name;
  final String? image;
  final int? subcategoryId;
  final int? categoryId;
  final String? slug;
  final List<SubChildCategory>? subchildcategories;

  ChildCategory({
    required this.id,
    required this.name,
    this.image,
    this.subcategoryId,
    this.categoryId,
    this.slug,
    this.subchildcategories,
  });

  factory ChildCategory.fromJson(Map<String, dynamic> json) {
    try {
      return ChildCategory(
        id: json['id'] is int
            ? json['id']
            : (json['id'] != null
                  ? int.tryParse(json['id'].toString()) ?? 0
                  : 0),
        name: json['name'] is String
            ? json['name']
            : json['name']?.toString() ?? '',
        image: json['image'] is String
            ? json['image']
            : json['image']?.toString(),
        subcategoryId: json['subcategory_id'] != null
            ? (json['subcategory_id'] is int
                  ? json['subcategory_id']
                  : int.tryParse(json['subcategory_id'].toString()))
            : null,
        categoryId: json['category_id'] != null
            ? (json['category_id'] is int
                  ? json['category_id']
                  : int.tryParse(json['category_id'].toString()))
            : null,
        slug: json['slug']?.toString(),
        subchildcategories: json['subchildcategories'] != null
            ? (json['subchildcategories'] as List<dynamic>)
                  .map(
                    (item) =>
                        SubChildCategory.fromJson(item as Map<String, dynamic>),
                  )
                  .toList()
            : null,
      );
    } catch (e) {
      return ChildCategory(id: 0, name: 'Unknown ChildCategory', image: null);
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'subcategory_id': subcategoryId,
      'category_id': categoryId,
      'slug': slug,
      'subchildcategories': subchildcategories?.map((s) => s.toJson()).toList(),
    };
  }

  bool get hasSubchildcategories =>
      subchildcategories != null && subchildcategories!.isNotEmpty;
}

class SubChildCategory {
  final int id;
  final String name;
  final String? image;
  final int? childcategoryId;
  final int? subcategoryId;
  final int? categoryId;
  final String? slug;
  final List<SubChildCategory>? subchildcategories;

  SubChildCategory({
    required this.id,
    required this.name,
    this.image,
    this.childcategoryId,
    this.subcategoryId,
    this.categoryId,
    this.slug,
    this.subchildcategories,
  });

  factory SubChildCategory.fromJson(Map<String, dynamic> json) {
    try {
      return SubChildCategory(
        id: json['id'] is int
            ? json['id']
            : (json['id'] != null
                  ? int.tryParse(json['id'].toString()) ?? 0
                  : 0),
        name: json['name'] is String
            ? json['name']
            : json['name']?.toString() ?? '',
        image: json['image'] is String
            ? json['image']
            : json['image']?.toString(),
        childcategoryId: json['childcategory_id'] != null
            ? (json['childcategory_id'] is int
                  ? json['childcategory_id']
                  : int.tryParse(json['childcategory_id'].toString()))
            : null,
        subcategoryId: json['subcategory_id'] != null
            ? (json['subcategory_id'] is int
                  ? json['subcategory_id']
                  : int.tryParse(json['subcategory_id'].toString()))
            : null,
        categoryId: json['category_id'] != null
            ? (json['category_id'] is int
                  ? json['category_id']
                  : int.tryParse(json['category_id'].toString()))
            : null,
        slug: json['slug']?.toString(),
        subchildcategories: json['subchildcategories'] != null
            ? (json['subchildcategories'] as List<dynamic>)
                  .map(
                    (item) =>
                        SubChildCategory.fromJson(item as Map<String, dynamic>),
                  )
                  .toList()
            : null,
      );
    } catch (e) {
      return SubChildCategory(
        id: 0,
        name: 'Unknown SubChildCategory',
        image: null,
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'childcategory_id': childcategoryId,
      'subcategory_id': subcategoryId,
      'category_id': categoryId,
      'slug': slug,
      'subchildcategories': subchildcategories?.map((s) => s.toJson()).toList(),
    };
  }

  bool get hasSubchildcategories =>
      subchildcategories != null && subchildcategories!.isNotEmpty;
}

class LatestProduct {
  final int id;
  final String sku;
  final String name;
  final String slug;
  final String? thumbnail;
  final num price;
  final num previousPrice;
  final int status;
  final int outOfStock;
  final String tags;
  final dynamic features;
  final dynamic tradeFeatures;
  final dynamic colors;
  final dynamic tradeColors;
  final String? isKit;
  final String? createdAt;
  final String slugUrl;
  final String? shortDescription;
  final int showFreightCostIcon;
  final int showFreeShippingIcon;
  final int showPrice;
  final int showAddToCart;
  final String? onSaleLine;
  final int specialProduct;

  bool get isSpecialProduct => specialProduct == 1;

  LatestProduct({
    required this.id,
    required this.sku,
    required this.name,
    required this.slug,
    required this.thumbnail,
    required this.price,
    required this.previousPrice,
    required this.status,
    required this.outOfStock,
    required this.tags,
    required this.features,
    this.tradeFeatures,
    this.colors,
    this.tradeColors,
    required this.isKit,
    required this.createdAt,
    required this.slugUrl,
    this.shortDescription,
    this.showFreightCostIcon = 0,
    this.showFreeShippingIcon = 0,
    this.showPrice = 1,
    this.showAddToCart = 1,
    this.onSaleLine,
    this.specialProduct = 0,
  });

  factory LatestProduct.fromJson(Map<String, dynamic> json) {
    num parseNum(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v;
      final s = v.toString().trim();
      return num.tryParse(s) ?? 0;
    }

    return LatestProduct(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      sku: (json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      thumbnail:
          (json['thumbnail'] == null ||
              (json['thumbnail'] as String?)?.isEmpty == true)
          ? null
          : json['thumbnail'].toString(),
      price: parseNum(json['price']),
      previousPrice: parseNum(json['previous_price']),
      status: json['status'] is int
          ? json['status']
          : int.tryParse('${json['status']}') ?? 0,
      outOfStock: json['out_of_stock'] is int
          ? json['out_of_stock']
          : int.tryParse('${json['out_of_stock']}') ?? 0,
      tags: (json['tags'] ?? '').toString(),
      features: json['features'],
      tradeFeatures: json['trade_features'],
      colors: json['colors'],
      tradeColors: json['trade_colors'],
      isKit: json['isKIT']?.toString(),
      createdAt: json['created_at']?.toString(),
      slugUrl: (json['slug_url'] ?? '').toString(),
      shortDescription: json['short_description']?.toString(),
      showFreightCostIcon: json['show_freight_cost_icon'] is int
          ? json['show_freight_cost_icon'] as int
          : int.tryParse(json['show_freight_cost_icon']?.toString() ?? '') ?? 0,
      showFreeShippingIcon: json['show_free_shipping_icon'] is int
          ? json['show_free_shipping_icon'] as int
          : int.tryParse(json['show_free_shipping_icon']?.toString() ?? '') ??
                0,
      showPrice: json['show_price'] is int
          ? json['show_price'] as int
          : int.tryParse(json['show_price']?.toString() ?? '') ?? 1,
      showAddToCart: json['show_add_to_cart'] is int
          ? json['show_add_to_cart'] as int
          : int.tryParse(json['show_add_to_cart']?.toString() ?? '') ?? 1,
      onSaleLine: json['onsale_line']?.toString(),
      specialProduct: json['special_product'] == true
          ? 1
          : int.tryParse(json['special_product']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sku': sku,
      'name': name,
      'slug': slug,
      'thumbnail': thumbnail,
      'price': price,
      'previous_price': previousPrice,
      'status': status,
      'out_of_stock': outOfStock,
      'tags': tags,
      'features': features,
      'trade_features': tradeFeatures,
      'colors': colors,
      'trade_colors': tradeColors,
      'isKIT': isKit,
      'created_at': createdAt,
      'slug_url': slugUrl,
      'short_description': shortDescription,
      'show_freight_cost_icon': showFreightCostIcon,
      'show_free_shipping_icon': showFreeShippingIcon,
      'show_price': showPrice,
      'show_add_to_cart': showAddToCart,
      'onsale_line': onSaleLine,
      'special_product': specialProduct,
    };
  }
}
