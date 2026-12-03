// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_sync_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// [OnboardingSyncState] derived from the relay and the sync status.

@ProviderFor(onboardingSyncState)
final onboardingSyncStateProvider = OnboardingSyncStateProvider._();

/// [OnboardingSyncState] derived from the relay and the sync status.

final class OnboardingSyncStateProvider
    extends
        $FunctionalProvider<
          OnboardingSyncState,
          OnboardingSyncState,
          OnboardingSyncState
        >
    with $Provider<OnboardingSyncState> {
  /// [OnboardingSyncState] derived from the relay and the sync status.
  OnboardingSyncStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingSyncStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingSyncStateHash();

  @$internal
  @override
  $ProviderElement<OnboardingSyncState> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnboardingSyncState create(Ref ref) {
    return onboardingSyncState(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingSyncState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingSyncState>(value),
    );
  }
}

String _$onboardingSyncStateHash() =>
    r'f28e9f31d415d83e01d6c0d5c130328d9501a74e';
