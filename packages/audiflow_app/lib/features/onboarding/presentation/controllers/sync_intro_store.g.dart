// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_intro_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(syncIntroStore)
final syncIntroStoreProvider = SyncIntroStoreProvider._();

final class SyncIntroStoreProvider
    extends $FunctionalProvider<SyncIntroStore, SyncIntroStore, SyncIntroStore>
    with $Provider<SyncIntroStore> {
  SyncIntroStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncIntroStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncIntroStoreHash();

  @$internal
  @override
  $ProviderElement<SyncIntroStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncIntroStore create(Ref ref) {
    return syncIntroStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncIntroStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncIntroStore>(value),
    );
  }
}

String _$syncIntroStoreHash() => r'a8566ead28abe8038ba60449a30eb0366c2b819f';
