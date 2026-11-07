/// Checkout state machine. Order status and payment status are tracked
/// separately by the server; this models only the customer's journey.
enum CheckoutStage {
  editing,
  quoting,
  ready,
  submitting,
  paymentRequired,
  paymentPending,
  confirmed,
  codConfirmed,
  recoverableFailure,
  cancelledOrExpired,
}

enum CheckoutEvent {
  edit,
  requestQuote,
  quoteReceived,
  quoteStale,
  submit,
  submitUncertain,
  onlinePaymentRequired,
  codAccepted,
  sdkCallback,
  serverConfirmedPaid,
  serverPaymentFailed,
  cancelled,
  expired,
  retry,
}

const _transitions = <CheckoutStage, Map<CheckoutEvent, CheckoutStage>>{
  CheckoutStage.editing: {CheckoutEvent.requestQuote: CheckoutStage.quoting},
  CheckoutStage.quoting: {
    CheckoutEvent.quoteReceived: CheckoutStage.ready,
    CheckoutEvent.edit: CheckoutStage.editing,
    CheckoutEvent.serverPaymentFailed: CheckoutStage.recoverableFailure,
  },
  CheckoutStage.ready: {
    CheckoutEvent.edit: CheckoutStage.editing,
    CheckoutEvent.quoteStale: CheckoutStage.quoting,
    CheckoutEvent.submit: CheckoutStage.submitting,
  },
  CheckoutStage.submitting: {
    CheckoutEvent.onlinePaymentRequired: CheckoutStage.paymentRequired,
    CheckoutEvent.codAccepted: CheckoutStage.codConfirmed,
    CheckoutEvent.quoteStale: CheckoutStage.quoting,
    // Uncertain outcome: never resubmit blindly; recover by idempotency key.
    CheckoutEvent.submitUncertain: CheckoutStage.paymentPending,
    CheckoutEvent.serverPaymentFailed: CheckoutStage.recoverableFailure,
  },
  CheckoutStage.paymentRequired: {
    // SDK callbacks are provisional: always verify with the server.
    CheckoutEvent.sdkCallback: CheckoutStage.paymentPending,
    CheckoutEvent.cancelled: CheckoutStage.recoverableFailure,
    CheckoutEvent.expired: CheckoutStage.cancelledOrExpired,
  },
  CheckoutStage.paymentPending: {
    CheckoutEvent.sdkCallback: CheckoutStage.paymentPending,
    CheckoutEvent.serverConfirmedPaid: CheckoutStage.confirmed,
    CheckoutEvent.serverPaymentFailed: CheckoutStage.recoverableFailure,
    CheckoutEvent.expired: CheckoutStage.cancelledOrExpired,
  },
  CheckoutStage.recoverableFailure: {
    CheckoutEvent.retry: CheckoutStage.paymentRequired,
    CheckoutEvent.edit: CheckoutStage.editing,
    CheckoutEvent.expired: CheckoutStage.cancelledOrExpired,
  },
  CheckoutStage.cancelledOrExpired: {CheckoutEvent.edit: CheckoutStage.editing},
};

bool isTerminal(CheckoutStage stage) =>
    stage == CheckoutStage.confirmed || stage == CheckoutStage.codConfirmed;

/// Returns the next stage, or throws [StateError] for an illegal transition so
/// bugs surface in tests instead of silently corrupting a purchase.
CheckoutStage nextCheckoutStage(CheckoutStage from, CheckoutEvent event) {
  final next = _transitions[from]?[event];
  if (next == null) {
    throw StateError('Illegal checkout transition: $from + $event');
  }
  return next;
}
