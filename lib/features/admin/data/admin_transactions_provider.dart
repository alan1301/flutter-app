import 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';

export 'package:hotel_mobile_app/features/admin/ledger/transactions_provider.dart';

typedef AdminTransactionsState = TransactionsState;
typedef AdminTransactionsNotifier = TransactionsNotifier;

/// Alias pointing to [transactionsProvider] so Dashboard, Notifications, Shell,
/// Bookings, and Ledger share a single source of truth.
final adminTransactionsProvider = transactionsProvider;
