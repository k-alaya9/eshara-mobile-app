/// The state a screen is in. Controllers expose one of these next to their data, so the UI never has to infer it.
enum ViewStatus {
  /// Nothing has been requested yet.
  idle,

  /// The first load is in progress and there is nothing to show.
  loading,

  /// Data is already shown and a refresh is in progress.
  refreshing,

  /// The data loaded and is not empty.
  success,

  /// The request succeeded and the answer had no items.
  empty,

  /// The last request failed. The controller's `failure` says why.
  error,
}
