import 'package:cloud_firestore/cloud_firestore.dart';

class LocationOption {
  LocationOption({
    required String code,
    required String name,
    List<String>? names,
    String? province,
  })  : code = code.trim(),
        name = name.trim(),
        names = List.unmodifiable(
          (names ?? const <String>[])
              .map((value) => value.toString().trim())
              .where((value) => value.isNotEmpty),
        ),
        province = _normaliseProvince(province);

  final String code;
  final String name;
  final List<String> names;
  final String? province;

  static String? _normaliseProvince(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  String get displayLabel {
    final provinceName = province;
    if (provinceName != null && provinceName.isNotEmpty) {
      return '$code - $name ($provinceName)';
    }
    return '$code - $name';
  }

  Map<String, dynamic> toMap() => {
        'code': code,
        'name': name,
        if (names.isNotEmpty) 'names': List<String>.from(names),
        if (province != null) 'province': province,
      };

  bool matchesQuery(String query) {
    final lowerQuery = query.toLowerCase();
    if (code.toLowerCase().startsWith(lowerQuery)) {
      return true;
    }
    if (name.toLowerCase().contains(lowerQuery)) {
      return true;
    }
    if (province?.toLowerCase().contains(lowerQuery) ?? false) {
      return true;
    }
    for (final alias in names) {
      if (alias.toLowerCase().contains(lowerQuery)) {
        return true;
      }
    }
    return false;
  }

  static LocationOption fromFirestore(
    Map<String, dynamic> data,
    String fallbackId,
  ) {
    final rawCode = (data['code'] ?? '').toString().trim();
    final code = rawCode.isNotEmpty ? rawCode : fallbackId;
    final rawName = (data['name'] ?? data['label'] ?? '').toString();
    final provinceRaw =
        (data['province'] ?? data['provincia'] ?? '').toString();
    final rawNames = List.from(data['names'] as List? ?? const []);
    final cleanedNames = rawNames
        .map((value) => value.toString().trim())
        .where((value) => value.isNotEmpty)
        .toList();
    final trimmedName = rawName.trim();
    final cleanName = trimmedName.isNotEmpty
        ? trimmedName
        : (cleanedNames.isNotEmpty ? cleanedNames.first : code);

    return LocationOption(
      code: code,
      name: cleanName,
      names: cleanedNames,
      province: provinceRaw,
    );
  }
}

class LocationRepository {
  LocationRepository._();

  static final LocationRepository instance = LocationRepository._();

  final Map<String, List<LocationOption>> _suggestionCache = {};
  final Map<String, LocationOption> _codeCache = {};

  Future<List<LocationOption>> load({int limit = 20}) {
    return suggestions('', limit: limit);
  }

  Future<List<LocationOption>> suggestions(String query,
      {int limit = 20}) async {
    final trimmed = query.trim();
    final cacheKey = trimmed.toLowerCase();
    final cached = _suggestionCache[cacheKey];
    if (cached != null) {
      return cached;
    }

    final collection = FirebaseFirestore.instance.collection('locations');
    final List<LocationOption> results = [];

    Query<Map<String, dynamic>> codeQuery =
        collection.orderBy('code').limit(limit);
    if (trimmed.isNotEmpty) {
      final prefix = trimmed.toUpperCase();
      codeQuery = collection
          .orderBy('code')
          .startAt([prefix]).endAt(['$prefix\uf8ff']).limit(limit);
    }

    try {
      final snap = await codeQuery.get();
      results.addAll(
        snap.docs
            .map((doc) => LocationOption.fromFirestore(doc.data(), doc.id))
            .where((item) => item.code.isNotEmpty && item.name.isNotEmpty),
      );

      // Si no hay resultados por código (por ejemplo, búsqueda por texto),
      // intenta por nombre.
      if (results.isEmpty && trimmed.isNotEmpty) {
        final lower = trimmed.toLowerCase();
        final namePrefix = lower[0].toUpperCase() + lower.substring(1);
        final nameSnap = await collection
            .orderBy('name')
            .startAt([namePrefix])
            .endAt(['$namePrefix\uf8ff'])
            .limit(limit)
            .get();
        results.addAll(
          nameSnap.docs
              .map((doc) => LocationOption.fromFirestore(doc.data(), doc.id))
              .where((item) => item.code.isNotEmpty && item.name.isNotEmpty),
        );
      }
    } catch (_) {
      // Ignorar errores puntuales devolviendo lista vacía.
    }

    final distinct = <String, LocationOption>{};
    for (final item in results) {
      distinct[item.code] = item;
      _codeCache[item.code.toLowerCase()] = item;
    }
    final suggestionList = distinct.values.toList(growable: false);
    _suggestionCache[cacheKey] = suggestionList;
    return suggestionList;
  }

  LocationOption? findByCode(String? code) {
    if (code == null || code.isEmpty) {
      return null;
    }
    return _codeCache[code.toLowerCase()];
  }

  LocationOption? match(String value) {
    final query = value.trim().toLowerCase();
    if (query.isEmpty) {
      return null;
    }
    for (final suggestion in _suggestionCache.values) {
      for (final item in suggestion) {
        if (item.matchesQuery(query)) {
          return item;
        }
      }
    }
    return null;
  }
}
