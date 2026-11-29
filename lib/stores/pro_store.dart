import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:mobx/mobx.dart';

import '../models/enums/log_level.dart';
import '../purchase_base.dart';
import '../types/enums/hive_keys.dart';
import '../types/enums/settings_keys.dart';
import '../utils/general_helper.dart';
import '../utils/pro_ids.dart';
import '../utils/pro_plan.dart';
import '../utils/pro_product.dart';
import '../utils/pro_purchase_service.dart';

part 'pro_store.g.dart';

class ProStore = _ProStore with _$ProStore;

/// Entitlement store for "Pro" (subscription pair + lifetime buy-out).
///
/// Two purchase backends sit behind [ProPurchaseService] (selection:
/// RevenueCat when configured — keys in `revenuecat_config.dart` — else
/// the legacy direct-`in_app_purchase` path):
///
/// - **RevenueCat (handlesEntitlement):** truth is the `pro` entitlement
///   in RevenueCat's `CustomerInfo` — expiry/renewal tracked server-side,
///   closing the legacy path's documented lapsed-subscription blind spot.
///   The state is mirrored into the `BoughtPro` settings flag for
///   offline/fast boot (RC's cached CustomerInfo stays the truth and
///   overwrites the mirror on every fetch/update). Reinstall recovery is
///   RC's job (CustomerInfo cache + restore) — the cold-start restore
///   below does NOT run on this path.
/// - **Legacy:** truth = the `BoughtPro` flag in the settings box,
///   written by [PurchaseBase] on purchased/restored purchase-stream
///   events (plus a once-per-install cold-start restore fired from
///   [init]). Lapsed subscription enforcement is NOT solvable here —
///   server-side receipt validation (or flipping on RevenueCat) is the
///   answer.
abstract class _ProStore with Store {
  final ProPurchaseService _service;

  StreamSubscription<BoxEvent>? _settingsSubscription;

  StreamSubscription<bool>? _entitlementSubscription;

  StreamSubscription<ProPlanState>? _planSubscription;

  _ProStore({ProPurchaseService? service})
    : this._service = service ?? ProPurchaseService();

  @observable
  bool boughtPro = false;

  /// Debug-only unlock (settings key `ProDebugOverride`) — consumed under
  /// `kDebugMode`, or a release build compiled with [kProReleaseTestUnlock]
  /// for dogfooding Pro-gated paths before the store products are
  /// purchasable. A release build without that define can never grant the
  /// entitlement this way.
  @observable
  bool debugOverride = false;

  /// All features are unlocked and free to use.
  @computed
  bool get isPro => true;

  /// Live store products for the paywall — empty while the products don't
  /// exist store-side (graceful placeholder state), loaded lazily via
  /// [loadProducts].
  final ObservableList<ProProduct> products = ObservableList();

  /// The user's Pro plan (RevenueCat path) - which switches the Pro page
  /// offers and whether a still-renewing subscription needs cancelling
  /// after a lifetime purchase. [ProPlanState.none] on the legacy path.
  @observable
  ProPlanState plan = ProPlanState.none;

  @observable
  bool pending = false;

  @observable
  String? lastError;

  /// True once the first [loadProducts] completed — distinguishes the
  /// initial product load (paywall shows skeleton rows) from later pending
  /// states like a restore, where the current pricing cards stay put.
  @observable
  bool productsLoaded = false;

  /// Fire-and-forget — backend init / cold-start restore must not block
  /// store creation.
  void init() {
    this.boughtPro = true;
    this.plan = const ProPlanState(currentPlan: kProLifetimeId);
    this.productsLoaded = true;
  }

  void dispose() {
    this._settingsSubscription?.cancel();
    this._entitlementSubscription?.cancel();
    this._planSubscription?.cancel();
  }


  /// Re-reads the plan (RevenueCat path). Failures keep the last known
  /// plan - it only decides which switches the Pro page offers. [fresh]
  /// skips the SDK's cache - after the store's own subscription sheet,
  /// where a cancel changes nothing the SDK sees by itself
  @action
  Future<void> refreshPlan({bool fresh = false}) async {
    try {
      final ProPlanState? plan = await this._service.fetchProPlan(fresh: fresh);
      if (plan != null) this.plan = plan;
    } catch (e) {
      GeneralHelper.advLog(
        'Pro plan fetch failed - $e',
        includeInLogs: true,
        level: LogLevel.Error,
      );
    }
  }


  @action
  Future<void> loadProducts() async {
    this.pending = true;
    this.lastError = null;
    try {
      if (!await this._service.isStoreAvailable()) {
        this.lastError = 'store-unavailable';
        return;
      }
      this.products
        ..clear()
        ..addAll(await this._service.queryProProducts());
    } catch (e) {
      GeneralHelper.advLog(
        'Pro product query failed - $e',
        includeInLogs: true,
        level: LogLevel.Error,
      );
      this.lastError = e.toString();
    } finally {
      this.productsLoaded = true;
      this.pending = false;
    }
  }

  @action
  Future<bool> buy(ProProduct product) async {
    this.pending = true;
    this.lastError = null;
    try {
      /// Switching subscription cadence (monthly -> yearly) replaces the
      /// running subscription; lifetime is a separate one-time purchase
      /// next to it
      final bool switchesSubscription =
          product.id != kProLifetimeId &&
          this.plan.currentPlan != null &&
          this.plan.currentPlan != kProLifetimeId;
      final bool bought = await this._service.buy(
        product,
        replacingSubscriptionStoreId: switchesSubscription
            ? this.plan.renewingSubscriptionStoreId
            : null,
      );
      if (bought) await this.refreshPlan();

      /// RevenueCat reports the entitlement synchronously on purchase —
      /// mirror it now instead of waiting for the CustomerInfo listener.
      /// (Legacy path: the purchase stream event sets the flag.)
      if (bought && this._service.handlesEntitlement) {
        await Hive.box<dynamic>(
          HiveKeys.Settings.name,
        ).put(SettingsKeys.BoughtPro.name, true);
      }
      return bought;
    } catch (e) {
      GeneralHelper.advLog(
        'Pro purchase failed - $e',
        includeInLogs: true,
        level: LogLevel.Error,
      );
      this.lastError = e.toString();
      return false;
    } finally {
      this.pending = false;
    }
  }

  /// Explicit restore (paywall button): sets the flag [PurchaseBase] reads
  /// to show the restored InfoDialog on the LEGACY path (the restored pro
  /// event consumes it). The flag is armed only for the duration of the
  /// restore call — if the restore completes without one (nothing to
  /// restore), it is disarmed here so a later spontaneous `restored` event
  /// can't show the dialog unprovoked.
  ///
  /// RevenueCat path: no purchase-stream event exists, so an explicit
  /// restore that comes back with an active entitlement shows the same
  /// dialog directly. The explicit restore also fires a direct-IAP
  /// plugin restore alongside — blacksmith (legacy, restore-only) is not
  /// part of the RC entitlement and its restored events only surface on
  /// the plugin stream handled by [PurchaseBase].
  @action
  Future<void> restore({required bool explicit}) async {
    this.pending = true;
    this.lastError = null;
    if (explicit) {
      PurchaseBase.restoreTriggeredExplicitly = true;
    }
    try {
      final bool restoredActive = await this._service.restore();
      if (explicit && this._service.handlesEntitlement) {
        /// RC's restore syncs only the pro entitlement — blacksmith (no
        /// longer sold, restore-only for legacy buyers) restores arrive
        /// on the direct IAP stream, so fire the plugin restore
        /// alongside. [PurchaseBase] picks the restored event up, sets
        /// `BoughtBlacksmith` and shows its own restored dialog. A
        /// failing plugin restore must not mask the pro restore result.
        try {
          await this._service.restoreLegacyPurchases();
        } catch (e) {
          GeneralHelper.advLog(
            'Legacy IAP restore failed - $e',
            includeInLogs: true,
            level: LogLevel.Error,
          );
        }
        if (restoredActive) {
          await Hive.box<dynamic>(
            HiveKeys.Settings.name,
          ).put(SettingsKeys.BoughtPro.name, true);
          showProRestoredDialog();
        }
      }
    } catch (e) {
      GeneralHelper.advLog(
        'Pro restore failed - $e',
        includeInLogs: true,
        level: LogLevel.Error,
      );
      this.lastError = e.toString();
    } finally {
      if (explicit) {
        PurchaseBase.restoreTriggeredExplicitly = false;
      }
      this.pending = false;
    }
  }

  /// Hidden debug toggle (paywall long-press / settings) — no-op in a
  /// release build unless compiled with [kProReleaseTestUnlock].
  @action
  void setDebugOverride(bool value) {
    if (!kDebugMode && !kProReleaseTestUnlock) return;
    Hive.box<dynamic>(
      HiveKeys.Settings.name,
    ).put(SettingsKeys.ProDebugOverride.name, value);
  }
}
