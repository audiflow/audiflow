/// Business logic and data layer for audiflow
library;

// Re-export audiflow_core types
export 'package:audiflow_core/audiflow_core.dart' show SimpleEpisodeData;

// Re-export audiflow_podcast for convenience
export 'package:audiflow_podcast/audiflow_podcast.dart'
    show
        PodcastFeed,
        PodcastItem,
        PodcastImage,
        PodcastChapter,
        PodcastTranscript,
        PodcastException,
        CacheOptions;

// Force update
export 'src/features/force_update/constants.dart';
export 'src/features/force_update/models/force_update_config.dart';
export 'src/features/force_update/models/update_decision.dart';
export 'src/features/force_update/providers/force_update_providers.dart';
export 'src/features/force_update/repositories/force_update_repository.dart';
export 'src/features/force_update/services/connectivity_failure.dart';
export 'src/features/force_update/services/force_update_evaluator.dart';

// Common models
export 'src/common/models/result.dart';
export 'src/common/models/paginated_response.dart';

// Common providers
export 'src/common/providers/background_task_canceller_provider.dart';
export 'src/common/providers/database_provider.dart';
export 'src/common/providers/http_client_provider.dart';
export 'src/common/providers/logger_provider.dart';
export 'src/common/providers/platform_providers.dart';
export 'src/common/services/dio_error_classification.dart';
export 'src/common/services/suspendable_writer.dart';

// Common datasources
export 'src/common/datasources/shared_preferences_datasource.dart';

// Feed feature
export 'src/features/feed/builders/podcast_builder.dart';
export 'src/features/feed/models/episode_filter.dart';
export 'src/features/feed/models/feed_parse_progress.dart';
export 'src/features/feed/models/preset_meta.dart';
export 'src/features/feed/models/preset_summary.dart';
export 'src/features/feed/models/root_meta.dart';
export 'src/features/feed/models/podcast_view_mode.dart';
export 'src/features/feed/models/podcast_sort_order.dart';
export 'src/features/feed/models/smart_playlist.dart';
export 'src/features/feed/models/episode_filter_entry.dart';
export 'src/features/feed/models/episode_filters.dart';
export 'src/features/feed/models/episode_item_config.dart';
export 'src/features/feed/models/episode_listing_config.dart';
export 'src/features/feed/models/episode_sort_rule.dart';
export 'src/features/feed/models/group_item_config.dart';
export 'src/features/feed/models/group_listing_config.dart';
export 'src/features/feed/models/grouping_config.dart';
export 'src/features/feed/models/selector_config.dart';
export 'src/features/feed/models/smart_playlist_definition.dart';
export 'src/features/feed/models/matcher.dart';
export 'src/features/feed/models/smart_playlist_group_def.dart';
export 'src/features/feed/models/preset_config.dart';
export 'src/features/feed/models/smart_playlist_sort.dart';
export 'src/features/feed/models/smart_playlist_title_extractor.dart';
export 'src/features/feed/models/smart_playlists.dart';
export 'src/features/feed/models/numbering_extractor.dart';
export 'src/features/feed/services/preset_loader.dart';
export 'src/features/feed/resolvers/season_number_resolver.dart';
export 'src/features/feed/resolvers/smart_playlist_resolver.dart';
export 'src/features/feed/resolvers/title_classifier_resolver.dart';
export 'src/features/feed/resolvers/title_discovery_resolver.dart';
export 'src/features/feed/resolvers/year_resolver.dart';
export 'src/features/feed/repositories/preset_config_repository.dart';
export 'src/features/feed/repositories/preset_config_repository_impl.dart';
export 'src/features/feed/services/config_assembler.dart';
export 'src/features/feed/services/episode_fingerprint.dart';
export 'src/features/feed/services/feed_parser_service.dart';
export 'src/features/feed/services/background_notification_service.dart';
export 'src/features/feed/services/notification_artwork_encoder.dart';
export 'src/features/feed/services/notification_artwork_files.dart';
export 'src/features/feed/services/test_notification_sender.dart';
export 'src/features/feed/services/background_refresh_service.dart';
export 'src/features/feed/services/feed_sync_diagnostic.dart';
export 'src/features/feed/services/dropped_episode_remover.dart';
export 'src/features/feed/services/feed_sync_executor.dart';
export 'src/features/feed/services/feed_sync_service.dart';
export 'src/features/feed/services/subscription_metadata_updater.dart';
export 'src/features/feed/models/feed_sync_result.dart';
export 'src/features/feed/models/new_episode_notification.dart';
export 'src/features/feed/services/effective_episode_title.dart';
export 'src/features/feed/services/episode_re_extraction_service.dart';
export 'src/features/feed/services/effective_thumbnails.dart';
export 'src/features/feed/services/smart_playlist_resolver_service.dart';

// Feed feature - Podcast View Preference
export 'src/features/feed/models/podcast_view_preference.dart';
export 'src/features/feed/models/smart_playlist_group_user_preference.dart';
export 'src/features/feed/models/smart_playlist_user_preference.dart';
export 'src/features/feed/providers/podcast_view_preference_providers.dart';
export 'src/features/feed/repositories/podcast_view_preference_repository.dart';

// Feed feature - Play Order Preference
export 'src/features/feed/datasources/local/play_order_preference_local_datasource.dart';
export 'src/features/feed/repositories/play_order_preference_repository.dart';

// Feed feature - Preset & Smart Playlist Providers
export 'src/features/feed/providers/preset_providers.dart';

// Feed feature - Smart Playlists
export 'src/features/feed/datasources/local/smart_playlist_local_datasource.dart';

// Feed feature - Episodes
export 'src/features/feed/models/episode.dart';
export 'src/features/feed/models/episode_ext.dart';
export 'src/features/feed/datasources/local/episode_local_datasource.dart';
export 'src/features/feed/repositories/episode_repository.dart';
export 'src/features/feed/repositories/episode_repository_impl.dart';
export 'src/features/feed/repositories/episode_favorite_repository.dart';
export 'src/features/feed/repositories/episode_favorite_repository_impl.dart';

// Player feature
export 'src/features/player/models/current_chapter.dart';
export 'src/features/player/models/now_playing_info.dart';
export 'src/features/player/models/playback_progress.dart';
export 'src/features/player/models/playback_state.dart';
export 'src/features/player/models/sleep_timer_config.dart';
export 'src/features/player/models/sleep_timer_event.dart';
export 'src/features/player/models/sleep_timer_state.dart';
export 'src/features/player/models/sleep_timer_time_left.dart';
export 'src/features/player/services/audio_playback_controller.dart';
export 'src/features/player/services/audio_player_service.dart';
export 'src/features/player/services/chapter_crossing_tracker.dart';
export 'src/features/player/services/effective_audio_settings_applier.dart';
export 'src/features/player/services/listen_session_tracker.dart';
export 'src/features/player/services/stream_cache_service.dart';
export 'src/features/player/services/now_playing_controller.dart';
export 'src/features/player/services/player_lifecycle_events.dart';
export 'src/features/player/services/sleep_timer_service.dart';
export 'src/features/player/services/sleep_timer_time_left_calculator.dart';
export 'src/features/player/datasources/local/sleep_timer_preferences_datasource.dart';
export 'src/features/player/controllers/sleep_timer_controller.dart';
export 'src/features/player/providers/current_chapter_providers.dart';
export 'src/features/player/providers/sleep_timer_providers.dart';
export 'src/features/player/providers/now_playing_speed_provider.dart';
export 'src/features/player/providers/sleep_timer_time_left_provider.dart';
export 'src/features/player/providers/episode_playback_history_provider.dart';

// Player feature - Playback History
export 'src/features/player/models/episode_with_progress.dart';
export 'src/features/player/models/playback_history.dart';
export 'src/features/player/datasources/local/playback_history_local_datasource.dart';
export 'src/features/player/repositories/playback_history_repository.dart';
export 'src/features/player/repositories/playback_history_repository_impl.dart';
export 'src/features/player/services/playback_history_service.dart';

// Download feature
export 'src/features/download/models/download_origin.dart';
export 'src/features/download/models/download_status.dart';
export 'src/features/download/datasources/local/download_local_datasource.dart';
export 'src/features/download/providers/download_providers.dart';
export 'src/features/download/repositories/download_repository.dart';
export 'src/features/download/repositories/download_repository_impl.dart';
export 'src/features/download/services/auto_download_enqueuer.dart';
export 'src/features/download/services/download_file_service.dart';
export 'src/features/download/services/download_queue_service.dart';
export 'src/features/download/services/auto_download_pause_service.dart';
export 'src/features/download/services/background_download_deleter.dart';
export 'src/features/download/services/background_download_service.dart';
export 'src/features/download/services/background_download_worker_lock.dart';
export 'src/features/download/services/download_file_remover.dart';
export 'src/features/download/services/download_retention_service.dart';
export 'src/features/download/services/download_service.dart';

// Isar collection models (schemas for Isar.open)
export 'src/features/download/models/download_file_removal.dart';
export 'src/features/download/models/download_task.dart';
export 'src/features/feed/models/smart_playlist_groups.dart';
export 'src/features/queue/models/queue_item.dart';
export 'src/features/subscription/models/subscriptions.dart';
export 'src/features/transcript/models/chapter_source.dart';
export 'src/features/transcript/models/episode_chapter.dart';
export 'src/features/transcript/models/episode_transcript.dart';
export 'src/features/transcript/models/transcript_segment_table.dart';

// Subscription feature
export 'src/features/subscription/datasources/local/subscription_local_datasource.dart';
export 'src/features/subscription/extensions/subscription_extensions.dart';
export 'src/features/subscription/providers/subscription_providers.dart';
export 'src/features/subscription/repositories/subscription_repository.dart';
export 'src/features/subscription/repositories/subscription_repository_impl.dart';

// Subscription feature - Cache Eviction
export 'src/features/subscription/services/podcast_cache_eviction_service.dart';

// Subscription feature - OPML
export 'src/features/subscription/models/opml_entry.dart';
export 'src/features/subscription/models/opml_import_result.dart';
export 'src/features/subscription/services/opml_import_service.dart';
export 'src/features/subscription/services/opml_parser_service.dart';

// Subscription feature - Feed links
export 'src/features/subscription/models/feed_link.dart';
export 'src/features/subscription/models/feed_link_exception.dart';
export 'src/features/subscription/services/feed_link_parser.dart';
export 'src/features/subscription/services/feed_link_resolver.dart';
export 'src/features/subscription/services/feed_placeholder_id.dart';
export 'src/features/subscription/services/feed_url_variants.dart';

// Re-export audiflow_search types for subscription extension
export 'package:audiflow_search/audiflow_search.dart' show Podcast;

// Queue feature
export 'src/features/queue/datasources/local/queue_local_datasource.dart';
export 'src/features/queue/models/playback_queue.dart';
export 'src/features/queue/providers/queue_providers.dart';
export 'src/features/queue/repositories/queue_repository.dart';
export 'src/features/queue/repositories/queue_repository_impl.dart';
export 'src/features/queue/services/queue_service.dart';

// Settings feature
export 'src/features/settings/datasources/local/podcast_audio_preference_local_datasource.dart';
export 'src/features/settings/models/audio_settings.dart';
export 'src/features/settings/models/audio_settings_scope.dart';
export 'src/features/settings/models/playback_effects.dart';
export 'src/features/settings/models/podcast_audio_preference.dart';
export 'src/features/settings/repositories/app_settings_repository.dart';
export 'src/features/settings/repositories/app_settings_repository_impl.dart';
export 'src/features/settings/providers/settings_providers.dart';
export 'src/features/settings/providers/playback_effects_settings_provider.dart';
export 'src/features/settings/providers/playback_speed_settings_provider.dart';
export 'src/features/settings/providers/podcast_audio_override_provider.dart';
export 'src/features/settings/repositories/podcast_audio_preference_repository.dart';
export 'src/features/settings/providers/developer_settings_provider.dart';
export 'src/features/settings/services/data_reset_service.dart';

// Transcript feature
export 'src/features/transcript/datasources/local/chapter_local_datasource.dart';
export 'src/features/transcript/datasources/local/transcript_local_datasource.dart';
export 'src/features/transcript/models/transcript_search_result.dart';
export 'src/features/transcript/providers/chapter_loader_provider.dart';
export 'src/features/transcript/providers/transcript_availability_providers.dart';
export 'src/features/transcript/providers/transcript_providers.dart';
export 'src/features/transcript/repositories/chapter_repository.dart';
export 'src/features/transcript/repositories/chapter_repository_impl.dart';
export 'src/features/transcript/repositories/transcript_repository.dart';
export 'src/features/transcript/repositories/transcript_repository_impl.dart';
export 'src/features/transcript/services/chapter_service.dart';
export 'src/features/transcript/services/transcript_service.dart';

// Station feature - models
export 'src/features/station/models/station.dart';
export 'src/features/station/models/station_duration_filter.dart';
export 'src/features/station/models/station_episode.dart';
export 'src/features/station/models/station_episode_sort.dart';
export 'src/features/station/models/station_podcast.dart';
export 'src/features/station/models/station_podcast_sort.dart';

// Station feature - datasources
export 'src/features/station/datasources/local/station_local_datasource.dart';
export 'src/features/station/datasources/local/station_episode_local_datasource.dart';
export 'src/features/station/datasources/local/station_podcast_local_datasource.dart';

// Station feature - repositories
export 'src/features/station/repositories/station_repository.dart';
export 'src/features/station/repositories/station_repository_impl.dart';
export 'src/features/station/repositories/station_podcast_repository.dart';
export 'src/features/station/repositories/station_podcast_repository_impl.dart';
export 'src/features/station/repositories/station_episode_repository.dart';
export 'src/features/station/repositories/station_episode_repository_impl.dart';

// Station feature - services
export 'src/features/station/services/station_reconciler.dart';
export 'src/features/station/services/station_reconciler_service.dart';

// Share feature
export 'src/features/share/models/deep_link_target.dart';
export 'src/features/share/services/share_link_builder.dart';
export 'src/features/share/services/deep_link_resolver.dart';
export 'src/features/share/providers/share_providers.dart';

// Review prompt feature
export 'src/features/review_prompt/models/review_prompt_stats.dart';
export 'src/features/review_prompt/providers/review_prompt_providers.dart';
export 'src/features/review_prompt/repositories/review_prompt_repository.dart';
export 'src/features/review_prompt/repositories/review_prompt_repository_impl.dart';
export 'src/features/review_prompt/services/review_prompt_evaluator.dart';
export 'src/features/review_prompt/services/review_prompt_trigger.dart';

// Install ID feature
export 'src/features/device_identity/device_id_repository.dart';
export 'src/features/device_identity/services/device_only_store.dart';
export 'src/features/device_identity/services/device_scoped_id_store.dart';
export 'src/features/install_id/repositories/install_id_repository.dart';
export 'src/features/install_id/repositories/install_id_repository_impl.dart';
export 'src/features/install_id/providers/install_id_providers.dart';

// Monitoring feature
export 'src/features/monitoring/models/analytics_event.dart';
export 'src/features/monitoring/providers/analytics_providers.dart';
export 'src/features/monitoring/services/analytics_service.dart';
export 'src/features/monitoring/testing/fake_analytics_service.dart';

// Parental control feature
export 'src/features/parental_control/models/parental_control_settings.dart';
export 'src/features/parental_control/models/podcast_parental_flags.dart';
export 'src/features/parental_control/models/unlock_state.dart';
export 'src/features/parental_control/repositories/parental_control_repository.dart';
export 'src/features/parental_control/services/parental_control_gate.dart';
export 'src/features/parental_control/services/parental_control_policy.dart';
export 'src/features/parental_control/services/pin_hasher.dart';
export 'src/features/parental_control/providers/parental_control_providers.dart';

// User state (sync-ready data model)
export 'src/features/user_state/models/episode_user_state.dart';
export 'src/features/user_state/models/hlc.dart';
export 'src/features/user_state/models/podcast_user_state.dart';
export 'src/features/user_state/models/queue_entry.dart';
export 'src/features/user_state/models/station_state.dart';
export 'src/features/user_state/models/outbox_op.dart';
export 'src/features/user_state/models/sync_key_alias.dart';
export 'src/features/user_state/models/synced_setting.dart';
export 'src/features/user_state/models/stable_keys.dart';
export 'src/features/user_state/models/sync_meta.dart';
export 'src/features/user_state/services/data_migration_runner.dart';
export 'src/features/user_state/services/episode_locator_backfill.dart';
export 'src/features/user_state/services/episode_user_state_access.dart';
export 'src/features/user_state/services/episode_user_state_backfill.dart';
export 'src/features/user_state/services/key_reconciler.dart';
export 'src/features/user_state/services/podcast_user_state_access.dart';
export 'src/features/user_state/services/podcast_user_state_backfill.dart';
export 'src/features/user_state/services/queue_entry_access.dart';
export 'src/features/user_state/services/queue_entry_backfill.dart';
export 'src/features/user_state/services/station_state_access.dart';
export 'src/features/user_state/services/station_state_backfill.dart';
export 'src/features/user_state/services/synced_settings_store.dart';
export 'src/features/snapshot/auto_snapshot_scheduler.dart';
export 'src/features/snapshot/backup_file.dart';
export 'src/features/snapshot/backup_restore_service.dart';
export 'src/features/snapshot/continuity_snapshot.dart';
export 'src/features/snapshot/restore_detector.dart';
export 'src/features/snapshot/restore_projector.dart';
export 'src/features/snapshot/snapshot_body.dart';
export 'src/features/snapshot/snapshot_exporter.dart';
export 'src/features/snapshot/snapshot_file.dart';
export 'src/features/snapshot/snapshot_merger.dart';

// Sync
export 'src/features/sync/crypto/sync_cipher.dart';
export 'src/features/sync/crypto/sync_credentials.dart';
export 'src/features/sync/engine/sync_engine.dart';
export 'src/features/sync/engine/sync_frame.dart';
export 'src/features/sync/engine/sync_session.dart';
export 'src/features/sync/engine/sync_transport.dart';
export 'src/features/sync/protocol/sync_messages.dart';
export 'src/features/sync/service/sync_controller.dart';
export 'src/features/sync/service/sync_device_names.dart';
export 'src/features/sync/service/sync_playback_bridge.dart';
export 'src/features/sync/service/sync_providers.dart';
export 'src/features/sync/service/sync_status.dart';
export 'src/features/sync/storage/sync_key_backup.dart';
export 'src/features/sync/storage/sync_key_store.dart';
export 'src/features/sync/transport/web_socket_transport.dart';
export 'src/features/user_state/sync/opaque_fields.dart';
export 'src/features/user_state/sync/proto_wire.dart';
export 'src/features/user_state/sync/user_state_codec.dart';
export 'src/features/user_state/sync/user_state_fields.dart';
export 'src/features/user_state/services/sync_meta_access.dart';
export 'src/features/user_state/services/user_state_store.dart';
export 'src/features/user_state/services/watch_query.dart';
