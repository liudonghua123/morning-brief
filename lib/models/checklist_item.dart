import 'package:flutter/foundation.dart';

/// Conditions under which a leaving-home checklist item should surface.
///
/// Items without a condition are always shown. Conditional items make the
/// morning briefing feel intelligent: "bring an umbrella" only appears when it
/// is actually going to rain.
enum ChecklistCondition {
  /// Always show.
  always,

  /// Show when rain or snow is expected within the next few hours.
  precipitation,

  /// Show when the apparent temperature is at or below 5°C.
  cold,

  /// Show when the apparent temperature is at or above 30°C.
  hot,

  /// Show when the wind speed is at or above 25 km/h.
  windy,

  /// Show when the air quality is unhealthy (US AQI > 150).
  poorAir,

  /// Show when the UV index is high (>= 6).
  highUv,

  /// Show when there is at least one schedule today.
  hasSchedule,

  /// Show on weekends only.
  weekend,
}

/// One item on the leaving-home checklist.
@immutable
class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.title,
    this.note = '',
    this.condition = ChecklistCondition.always,
    this.enabled = true,
    this.sortOrder = 0,
    this.builtIn = false,
  });

  final String id;
  final String title;
  final String note;
  final ChecklistCondition condition;
  final bool enabled;
  final int sortOrder;

  /// Built-in items ship with the app and cannot be deleted, only disabled.
  final bool builtIn;

  ChecklistItem copyWith({
    String? title,
    String? note,
    ChecklistCondition? condition,
    bool? enabled,
    int? sortOrder,
  }) {
    return ChecklistItem(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      condition: condition ?? this.condition,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
      builtIn: builtIn,
    );
  }

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    return ChecklistItem(
      id: json['id'] as String,
      title: json['title'] as String,
      note: json['note'] as String? ?? '',
      condition: ChecklistCondition.values.firstWhere(
        (e) => e.name == json['condition'],
        orElse: () => ChecklistCondition.always,
      ),
      enabled: json['enabled'] as bool? ?? true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      builtIn: json['builtIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'note': note,
    'condition': condition.name,
    'enabled': enabled,
    'sortOrder': sortOrder,
    'builtIn': builtIn,
  };

  /// The default set installed on first launch.
  static List<ChecklistItem> defaults() {
    var i = 0;
    ChecklistItem make(
      String id,
      String title,
      String note,
      ChecklistCondition condition,
    ) {
      return ChecklistItem(
        id: id,
        title: title,
        note: note,
        condition: condition,
        sortOrder: i++,
        builtIn: true,
      );
    }

    return <ChecklistItem>[
      make(
        'keys',
        'Keys',
        'Door keys, car keys, access card',
        ChecklistCondition.always,
      ),
      make(
        'wallet',
        'Wallet & ID',
        'Cash, cards, ID',
        ChecklistCondition.always,
      ),
      make('phone', 'Phone', 'Charged above 20%', ChecklistCondition.always),
      make(
        'umbrella',
        'Umbrella',
        'Rain or snow expected today',
        ChecklistCondition.precipitation,
      ),
      make(
        'mask',
        'Mask',
        'Air quality is poor today',
        ChecklistCondition.poorAir,
      ),
      make('coat', 'Warm coat', 'Feels cold outside', ChecklistCondition.cold),
      make(
        'sunscreen',
        'Sunscreen & sunglasses',
        'UV index is high',
        ChecklistCondition.highUv,
      ),
      make(
        'powerbank',
        'Power bank',
        'Long day ahead, several schedules',
        ChecklistCondition.hasSchedule,
      ),
      make(
        'water',
        'Water bottle',
        'It is hot outside',
        ChecklistCondition.hot,
      ),
      make(
        'windows',
        'Close windows',
        'Strong wind today',
        ChecklistCondition.windy,
      ),
      make(
        'documents',
        'Documents & laptop',
        'Weekend plans may differ',
        ChecklistCondition.weekend,
      ),
    ];
  }
}
