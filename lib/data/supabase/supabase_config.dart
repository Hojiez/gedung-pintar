/// The Supabase project the app talks to.
///
/// Both values are public by design: the publishable key only allows what
/// the database's Row Level Security rules allow (see supabase/migrations).
/// The secret key is never in the app.
abstract final class SupabaseConfig {
  static const url = 'https://aogzsiaawshixduwyvdv.supabase.co';
  static const publishableKey =
      'sb_publishable_KTPJ5uaF_6B5mUn-cuyNIg_rX7W2JCP';
}
