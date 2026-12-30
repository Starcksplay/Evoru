/// Compile-time flag separating Stable and Beta builds.
///
/// Pass `--dart-define=EVORU_BETA=true` when compiling a Beta APK so
/// Experimental features (One Euro stroke tuning, Beta update channel) are
/// included. Stable builds omit the flag (default `false`), allowing Dart AOT
/// to tree-shake Experimental code out of the release binary.
const bool kEvoruBetaBuild = bool.fromEnvironment(
  'EVORU_BETA',
  defaultValue: false,
);
