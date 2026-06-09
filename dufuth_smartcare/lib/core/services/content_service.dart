import '../config/app_config.dart';
import '../models/faq_item.dart';
import '../models/hospital_info.dart';
import 'api_service.dart';

class _CachedValue<T> {
  const _CachedValue({
    required this.value,
    required this.expiresAt,
  });

  final T value;
  final DateTime expiresAt;

  bool get isValid => DateTime.now().isBefore(expiresAt);
}

class ContentService {
  ContentService({ApiService? apiService})
      : _apiService = apiService ?? ApiService(baseUrl: AppConfig.apiBaseUrl);

  final ApiService _apiService;
  static const Duration _cacheTtl = Duration(minutes: 10);
  _CachedValue<HospitalInfo>? _hospitalInfoCache;
  _CachedValue<List<FaqItem>>? _faqCache;

  Future<HospitalInfo> fetchHospitalInfo({bool forceRefresh = false}) async {
    final cached = _hospitalInfoCache;
    if (!forceRefresh && cached != null && cached.isValid) {
      return cached.value;
    }

    final response = await _apiService.get(
      path: '/hospital-info',
    );
    final info = HospitalInfo.fromJson(response);
    _hospitalInfoCache = _CachedValue(
      value: info,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return info;
  }

  Future<List<FaqItem>> fetchFaqItems({bool forceRefresh = false}) async {
    final cached = _faqCache;
    if (!forceRefresh && cached != null && cached.isValid) {
      return cached.value;
    }

    final response = await _apiService.getList(
      path: '/faq',
    );
    final items = response
        .map((item) => FaqItem.fromJson(item as Map<String, dynamic>))
        .toList();
    _faqCache = _CachedValue(
      value: items,
      expiresAt: DateTime.now().add(_cacheTtl),
    );
    return items;
  }
}
