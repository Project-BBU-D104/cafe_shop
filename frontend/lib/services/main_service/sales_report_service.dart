import 'package:frontend/services/api_service.dart';

class SalesReportService {
  final ApiService _api = ApiService();

  static const String endpoint = 'reports/sales';

  Future<Map<String, dynamic>> fetchTopProducts() async {
    final result = await _api.get('reports/top-products');
    return Map<String, dynamic>.from(result['data'] as Map);
  }

  /// GET reports/sales — no dates means Today in the shop's timezone;
  /// a custom range sends both shop-local YYYY-MM-DD dates.
  /// shortcut: the query rides in the path because ApiService has no query
  /// support (same pattern as OrderService.getOrders).
  Future<Map<String, dynamic>> fetch({String? from, String? to}) async {
    final String query = from == null || to == null
        ? ''
        : '?from=${Uri.encodeQueryComponent(from)}&to=${Uri.encodeQueryComponent(to)}';

    final result = await _api.get('$endpoint$query');

    return Map<String, dynamic>.from(result['data'] as Map);
  }
}
