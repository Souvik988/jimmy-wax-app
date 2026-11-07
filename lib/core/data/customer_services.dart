import 'catalog.dart';

class CustomerOrderPage {
  const CustomerOrderPage(this.items, this.nextCursor);
  final List<PurchaseOrder> items;
  final String? nextCursor;
}

/// Optional capabilities keep preview/test repositories small; production implements every method.
abstract interface class CustomerServices {
  Future<CustomerOrderPage> orderHistory({String? cursor});
  Future<PurchaseOrder> orderDetail(String id);
  Future<List<Map<String, dynamic>>> orderShipments(String id);
  Future<void> cancelCustomerOrder(String id, String reason);
  Future<List<Map<String, dynamic>>> orderReturns(String id);
  Future<void> requestCustomerReturn(
    String id,
    String reason,
    List<Map<String, int>> items,
  );
  Future<String> invoiceDocument(String id);
  Future<Map<String, dynamic>> publishedContent(String name);
  Future<List<Map<String, dynamic>>> notifications({String? cursor});
  Future<void> readNotification(String id);
  Future<Map<String, dynamic>> accountProfile();
  Future<void> updateAccountProfile(String name, String phone);
  Future<Map<String, dynamic>> exportAccount();
  Future<void> deleteCustomerAccount({String? password, String? code});
  Future<void> requestPasswordReset(String email);
  Future<void> resetAccountPassword(String token, String password);
  Future<void> verifyAccountEmail(String token);
}
