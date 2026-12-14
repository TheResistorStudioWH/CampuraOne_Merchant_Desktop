import '../../l10n/ui_strings.dart';

import 'dart:convert';

import 'models.dart';

DateTime _requiredDate(Object? value, String field) {
  final parsed = DateTime.tryParse(
    value?.toString().replaceFirst(' ', 'T') ?? '',
  );
  if (parsed == null)
    throw FormatException(uiStrings.isNotAValidDateAnd((field).toString()));
  return parsed;
}

DateTime? _optionalDate(Object? value, String field) =>
    value == null ? null : _requiredDate(value, field);

int _requiredId(Object? value, String field) {
  final parsed = value is int ? value : int.tryParse(value?.toString() ?? '');
  if (parsed == null || parsed < 1)
    throw FormatException(uiStrings.mustBeAPositiveInteger((field).toString()));
  return parsed;
}

int? _optionalId(Object? value, String field) =>
    value == null ? null : _requiredId(value, field);

List<Map<String, dynamic>> _objects(Object? value, String field) {
  if (value is! List)
    throw FormatException(uiStrings.mustBeAnArray((field).toString()));
  return value
      .map((item) {
        if (item is! Map)
          throw FormatException(
            uiStrings.mustContainObjects((field).toString()),
          );
        return Map<String, dynamic>.from(item);
      })
      .toList(growable: false);
}

class PromotionEvent {
  const PromotionEvent({
    required this.saleId,
    required this.startTime,
    required this.createdAt,
    required this.updatedAt,
    this.productId,
    this.saleRule,
    this.endTime,
  });

  final int saleId;
  final int? productId;
  final String? saleRule;
  final DateTime startTime;
  final DateTime? endTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayTitle => saleRule?.trim().isNotEmpty == true
      ? saleRule!.trim()
      : uiStrings.promotion;

  String statusAt(DateTime now) {
    if (startTime.isAfter(now)) return uiStrings.upcoming;
    if (endTime != null && endTime!.isBefore(now)) return uiStrings.ended;
    return uiStrings.active;
  }

  factory PromotionEvent.fromJson(Map<String, dynamic> json) => PromotionEvent(
    saleId: _requiredId(json['saleID'], 'saleID'),
    productId: _optionalId(json['productID'], 'productID'),
    saleRule: json['saleRule'] as String?,
    startTime: _requiredDate(json['startTime'], 'startTime'),
    endTime: _optionalDate(json['endTime'], 'endTime'),
    createdAt: _optionalDate(json['createdAt'], 'createdAt') ?? DateTime(1970),
    updatedAt: _optionalDate(json['updatedAt'], 'updatedAt') ?? DateTime(1970),
  );

  Map<String, dynamic> toJson() => {
    'saleID': saleId,
    'productID': productId,
    'saleRule': saleRule,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

class PromotionDraft {
  const PromotionDraft({
    required this.saleRule,
    required this.startTime,
    this.endTime,
    this.productId,
  });

  final String saleRule;
  final int? productId;
  final DateTime startTime;
  final DateTime? endTime;

  Map<String, String> validationErrors(CatalogSnapshot catalog) {
    final errors = <String, String>{};
    if (saleRule.trim().isEmpty)
      errors['saleRule'] = uiStrings.enterThePromotionTerms;
    if (productId != null && catalog.productById(productId!) == null) {
      errors['productID'] = uiStrings.theSelectedProductDoesNotExist;
    }
    if (endTime != null && !endTime!.isAfter(startTime)) {
      errors['endTime'] = uiStrings.endTimeMustBeAfterStart;
    }
    return errors;
  }

  PromotionEvent toEvent(int id, DateTime createdAt, DateTime updatedAt) =>
      PromotionEvent(
        saleId: id,
        productId: productId,
        saleRule: saleRule.trim(),
        startTime: startTime,
        endTime: endTime,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class Advertisement {
  const Advertisement({
    required this.adId,
    required this.saleId,
    required this.startTime,
    required this.type,
    required this.img,
    required this.createdAt,
    required this.updatedAt,
    this.endTime,
  });

  final int adId;
  final int saleId;
  final DateTime startTime;
  final DateTime? endTime;
  final String type;
  final String img;
  final DateTime createdAt;
  final DateTime updatedAt;

  String statusAt(DateTime now) {
    if (startTime.isAfter(now)) return uiStrings.upcoming;
    if (endTime != null && endTime!.isBefore(now)) return uiStrings.ended;
    return uiStrings.inPreviewPeriod;
  }

  factory Advertisement.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    final img = json['img'];
    if (type != 'S' && type != 'L') {
      throw FormatException(uiStrings.typeMustBeSOrL);
    }
    if (img is! String || img.trim().isEmpty) {
      throw FormatException(uiStrings.imageMustBeANonEmpty);
    }
    return Advertisement(
      adId: _requiredId(json['adID'], 'adID'),
      saleId: _requiredId(json['saleID'], 'saleID'),
      startTime: _requiredDate(json['startTime'], 'startTime'),
      endTime: _optionalDate(json['endTime'], 'endTime'),
      type: type as String,
      img: img,
      createdAt:
          _optionalDate(json['createdAt'], 'createdAt') ?? DateTime(1970),
      updatedAt:
          _optionalDate(json['updatedAt'], 'updatedAt') ?? DateTime(1970),
    );
  }

  Map<String, dynamic> toJson() => {
    'adID': adId,
    'saleID': saleId,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'type': type,
    'img': img,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

class AdvertisementDraft {
  const AdvertisementDraft({
    required this.saleId,
    required this.startTime,
    required this.type,
    required this.img,
    this.endTime,
  });

  final int saleId;
  final DateTime startTime;
  final DateTime? endTime;
  final String type;
  final String img;

  Map<String, String> validationErrors(MarketingSnapshot snapshot) {
    final errors = <String, String>{};
    final promotion = snapshot.promotionById(saleId);
    if (promotion == null) {
      errors['saleID'] = uiStrings.theLinkedPromotionDoesNotExist;
      return errors;
    }
    if (type != 'S' && type != 'L') errors['type'] = uiStrings.adSizeMustBeSOr;
    if (img.trim().isEmpty) errors['img'] = uiStrings.chooseADemoImage;
    if (endTime != null && !endTime!.isAfter(startTime)) {
      errors['endTime'] = uiStrings.endTimeMustBeAfterStart;
    }
    if (startTime.isBefore(promotion.startTime) ||
        (promotion.endTime != null && startTime.isAfter(promotion.endTime!)) ||
        (promotion.endTime != null && endTime == null) ||
        (endTime != null &&
            promotion.endTime != null &&
            endTime!.isAfter(promotion.endTime!))) {
      errors['period'] = uiStrings.theAdMustRunWithinThe;
    }
    return errors;
  }

  Advertisement toAdvertisement(
    int id,
    DateTime createdAt,
    DateTime updatedAt,
  ) => Advertisement(
    adId: id,
    saleId: saleId,
    startTime: startTime,
    endTime: endTime,
    type: type,
    img: img,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

class MarketingSnapshot {
  const MarketingSnapshot({
    this.promotions = const [],
    this.advertisements = const [],
  });

  final List<PromotionEvent> promotions;
  final List<Advertisement> advertisements;

  factory MarketingSnapshot.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map)
      throw FormatException(uiStrings.marketingDataMustBeAJson);
    final json = Map<String, dynamic>.from(decoded);
    final snapshot = MarketingSnapshot(
      promotions: _objects(
        json['promotions'],
        'promotions',
      ).map(PromotionEvent.fromJson).toList(growable: false),
      advertisements: _objects(
        json['advertisements'],
        'advertisements',
      ).map(Advertisement.fromJson).toList(growable: false),
    );
    if (snapshot.advertisements.any(
      (ad) => snapshot.promotionById(ad.saleId) == null,
    )) {
      throw FormatException(uiStrings.thisAdReferencesAMissingPromotion);
    }
    return snapshot;
  }

  PromotionEvent? promotionById(int id) {
    for (final item in promotions) {
      if (item.saleId == id) return item;
    }
    return null;
  }

  List<Advertisement> adsFor(int saleId) =>
      advertisements.where((ad) => ad.saleId == saleId).toList(growable: false);

  MarketingSnapshot copyWith({
    List<PromotionEvent>? promotions,
    List<Advertisement>? advertisements,
  }) => MarketingSnapshot(
    promotions: promotions ?? this.promotions,
    advertisements: advertisements ?? this.advertisements,
  );

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'promotions': promotions.map((item) => item.toJson()).toList(),
    'advertisements': advertisements.map((item) => item.toJson()).toList(),
  };
}
