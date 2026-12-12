/// Identifies an electrical circuit channel (GDD §11).
///
/// Different channels must never merge. The engine only compares ids;
/// colours and symbols for each channel are chosen by the presentation layer.
extension type const ChannelId(int value) {
  /// The single channel used by early levels.
  static const ChannelId primary = ChannelId(0);
}
