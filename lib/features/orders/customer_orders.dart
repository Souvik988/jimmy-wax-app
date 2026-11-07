part of '../../main.dart';

String customerOrderStatus(String status) => switch (status) {
  'pending_payment' => 'Awaiting payment',
  'out_for_delivery' => 'Out for delivery',
  _ =>
    status.isEmpty
        ? 'Order'
        : status[0].toUpperCase() + status.substring(1).replaceAll('_', ' '),
};

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.order, required this.openTab});
  final ValueNotifier<PurchaseOrder?> order;
  final ValueChanged<int> openTab;
  @override
  State<OrdersScreen> createState() => _CustomerOrdersState();
}

class _CustomerOrdersState extends State<OrdersScreen> {
  CustomerServices? _service;
  final List<PurchaseOrder> _items = [];
  String? _cursor, _error;
  bool _loading = false, _started = false;
  StreamSubscription<bool>? _auth;
  int _generation = 0;
  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final repository = StoreRuntime.maybeOf(context)?.repository;
    if (repository?.isAuthenticated == false) {
      _started = false;
      _items.clear();
      _cursor = null;
    } else if (!_started && _service != null) {
      _started = true;
      unawaited(_load(reset: true));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = StoreRuntime.maybeOf(context)?.repository;
    if (repository != null && repository is CustomerServices) {
      _service = repository as CustomerServices;
      _auth ??= repository.authChanges.listen((signedIn) {
        if (!mounted) return;
        _generation++;
        setState(() {
          _items.clear();
          _cursor = null;
          _error = null;
          _loading = false;
          _started = signedIn;
        });
        if (signedIn) unawaited(_load(reset: true));
      });
      if (!_started && repository.isAuthenticated) {
        _started = true;
        unawaited(_load(reset: true));
      }
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (!mounted || _loading || _service == null) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _service!.orderHistory(cursor: reset ? null : _cursor);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _items.clear();
        final existing = _items.map((o) => o.serverId).toSet();
        _items.addAll(page.items.where((o) => !existing.contains(o.serverId)));
        _cursor = page.nextCursor;
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = describeError(error));
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ValueListenableBuilder<PurchaseOrder?>(
      valueListenable: widget.order,
      builder: (context, latest, _) {
        final shown = _service == null
            ? (latest == null ? <PurchaseOrder>[] : [latest])
            : _items;
        return RefreshIndicator(
          onRefresh: () => _load(reset: true),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text('My Orders', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: AppColors.error)),
              if (_error != null)
                TextButton(
                  onPressed: () => _load(reset: true),
                  child: const Text('Retry order history'),
                ),
              if (_loading) const LinearProgressIndicator(),
              if (!_loading && shown.isEmpty && _error == null)
                SizedBox(
                  height: 440,
                  child: MascotEmptyState(
                    art: MascotSceneArt.emptyOrders,
                    artKey: 'empty-orders-art',
                    title: 'No Orders Yet',
                    body:
                        'Your premium care journey starts with your first order.',
                    actionLabel: 'Browse care',
                    onAction: () => widget.openTab(1),
                  ),
                ),
              for (final order in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(order.id),
                      subtitle: Text(
                        '${customerOrderStatus(order.status)} · ${order.payable}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => TrackingScreen(order: order),
                            ),
                          ).then((_) {
                            if (mounted && _service != null) {
                              unawaited(_load(reset: true));
                            }
                          }),
                    ),
                  ),
                ),
              if (_cursor != null)
                TextButton(
                  onPressed: _loading ? null : () => _load(),
                  child: const Text('Load more orders'),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.order});
  final PurchaseOrder order;
  @override
  State<TrackingScreen> createState() => _CustomerTrackingState();
}

class _CustomerTrackingState extends State<TrackingScreen>
    with WidgetsBindingObserver {
  late PurchaseOrder _order = widget.order;
  CustomerServices? _service;
  List<Map<String, dynamic>> _shipments = [], _returns = [];
  String? _error, _trackingError;
  bool _loading = false, _started = false, _busy = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = StoreRuntime.maybeOf(context)?.repository;
    if (!_started &&
        repository is CustomerServices &&
        _order.serverId != null) {
      _started = true;
      _service = repository as CustomerServices;
      unawaited(_load());
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (_service != null &&
        ![
          'delivered',
          'cancelled',
          'expired',
          'returned',
        ].contains(_order.status)) {
      _timer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => unawaited(_load()),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    final id = _order.serverId;
    if (!mounted || _service == null || id == null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _trackingError = null;
    });
    try {
      final order = await _service!.orderDetail(id);
      if (mounted) setState(() => _order = order);
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    }
    try {
      final shipments = await _service!.orderShipments(id);
      if (mounted) setState(() => _shipments = shipments);
    } catch (error) {
      if (mounted) setState(() => _trackingError = describeError(error));
    }
    try {
      final returns = await _service!.orderReturns(id);
      if (mounted) setState(() => _returns = returns);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Return history: ${describeError(error)}');
      }
    }
    if (mounted) {
      setState(() => _loading = false);
      _startTimer();
    }
  }

  Future<void> _action(Future<void> Function() run) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await run();
      await _load();
    } catch (error) {
      await _load();
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _reason(String title) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason'),
            onChanged: (_) => update(() {}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep order'),
            ),
            FilledButton(
              onPressed: controller.text.trim().length < 3
                  ? null
                  : () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _return() async {
    final quantities = <int, int>{};
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Request a return'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Choose quantities to return. The store checks eligibility and the return window.',
                ),
                for (final line in _order.lines)
                  if (line.orderItemId != null)
                    TextField(
                      key: ValueKey(line.orderItemId),
                      decoration: InputDecoration(
                        labelText:
                            '${line.product.name} · ${line.product.subtitle} (0–${line.quantity})',
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (raw) => update(() {
                        quantities[line.orderItemId!] = (int.tryParse(raw) ?? 0)
                            .clamp(0, line.quantity);
                      }),
                    ),
                TextField(
                  controller: reason,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Reason'),
                  onChanged: (_) => update(() {}),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  reason.text.trim().length < 3 ||
                      !quantities.values.any((n) => n > 0)
                  ? null
                  : () => Navigator.pop(context, true),
              child: const Text('Submit request'),
            ),
          ],
        ),
      ),
    );
    final note = reason.text.trim();
    reason.dispose();
    if (confirmed == true && mounted) {
      await _action(
        () => _service!.requestCustomerReturn(
          _order.serverId!,
          note,
          quantities.entries
              .where((e) => e.value > 0)
              .map((e) => {'orderItemId': e.key, 'quantity': e.value})
              .toList(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = switch (_order.status) {
      'processing' || 'confirmed' => OrderJourneyStatus.processing,
      'shipped' => OrderJourneyStatus.shipped,
      'out_for_delivery' => OrderJourneyStatus.outForDelivery,
      'delivered' => OrderJourneyStatus.delivered,
      _ => OrderJourneyStatus.placed,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order details'),
        actions: [
          if (_service != null)
            IconButton(
              tooltip: 'Refresh order',
              onPressed: _loading ? null : () => _load(),
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: OrderDetailView(
          order: _order,
          status: stage,
          extra: [
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            if (_trackingError != null)
              Text(
                'Tracking unavailable: $_trackingError',
                style: const TextStyle(color: AppColors.error),
              ),
            for (final shipment in _shipments)
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${shipment['courier']} · ${shipment['trackingNumber']}',
                    ),
                    Text(
                      customerOrderStatus(shipment['status'] as String? ?? ''),
                    ),
                    for (final event
                        in (shipment['events'] as List? ?? const []))
                      Text(
                        '${event['occurredAt']} · ${event['description'] ?? event['status']}',
                      ),
                  ],
                ),
              ),
            for (final item in _returns)
              ListTile(
                title: Text('Return: ${item['status']}'),
                subtitle: Text(
                  '${item['decisionNote'] ?? item['reason'] ?? ''}',
                ),
              ),
            if (_service != null)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _action(() async {
                            final html = await _service!.invoiceDocument(
                              _order.serverId!,
                            );
                            await SharePlus.instance.share(
                              ShareParams(
                                files: [
                                  XFile.fromData(
                                    Uint8List.fromList(utf8.encode(html)),
                                    mimeType: 'text/html',
                                    name: 'invoice-${_order.id}.html',
                                  ),
                                ],
                              ),
                            );
                          }),
                    child: const Text('Share invoice'),
                  ),
                  if (['pending_payment', 'placed'].contains(_order.status))
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final reason = await _reason(
                                'Cancel this order?',
                              );
                              if (reason != null && mounted) {
                                await _action(
                                  () => _service!.cancelCustomerOrder(
                                    _order.serverId!,
                                    reason,
                                  ),
                                );
                              }
                            },
                      child: const Text('Cancel order'),
                    ),
                  if (_order.status == 'delivered' &&
                      !_returns.any(
                        (r) => ![
                          'rejected',
                          'closed',
                          'cancelled',
                          'refunded',
                        ].contains(r['status']),
                      ))
                    TextButton(
                      onPressed: _busy ? null : _return,
                      child: const Text('Request a return'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
