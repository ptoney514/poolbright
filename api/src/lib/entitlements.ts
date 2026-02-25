import { users } from "../db/schema";

type UserRow = typeof users.$inferSelect;

export type ResolvedManualCompEntitlement = {
  manualComp: boolean;
  manualCompReason: string | null;
  manualCompExpiresAt: Date | null;
};

export type ResolvedAppStoreEntitlement = {
  appStoreActive: boolean;
  appStoreProductId: string | null;
  appStoreExpiresAt: Date | null;
  appStoreEnvironment: string | null;
};

export type EffectiveEntitlements = ResolvedManualCompEntitlement &
  ResolvedAppStoreEntitlement & {
    hasProAccess: boolean;
    accessTier: "free" | "complimentary" | "pro";
    accessSource: "none" | "manual_comp" | "app_store";
  };

export function resolveManualCompEntitlement(
  user: UserRow,
  now = new Date()
): ResolvedManualCompEntitlement {
  const isEnabled = Boolean(user.manualComp);
  const expiresAt = user.manualCompExpiresAt;
  const isActive = isEnabled && (!expiresAt || expiresAt > now);

  return {
    manualComp: isActive,
    manualCompReason: isActive ? user.manualCompReason : null,
    manualCompExpiresAt: isActive ? expiresAt : null,
  };
}

export function resolveAppStoreEntitlement(
  user: UserRow,
  now = new Date()
): ResolvedAppStoreEntitlement {
  const expiresAt = user.appStoreExpiresAt;
  const isActive = Boolean(expiresAt && expiresAt > now);

  return {
    appStoreActive: isActive,
    appStoreProductId: user.appStoreProductId,
    appStoreExpiresAt: expiresAt,
    appStoreEnvironment: user.appStoreEnvironment,
  };
}

export function resolveEffectiveEntitlements(
  user: UserRow,
  now = new Date()
): EffectiveEntitlements {
  const manualComp = resolveManualCompEntitlement(user, now);
  const appStore = resolveAppStoreEntitlement(user, now);

  const hasProAccess = manualComp.manualComp || appStore.appStoreActive;

  let accessTier: EffectiveEntitlements["accessTier"] = "free";
  let accessSource: EffectiveEntitlements["accessSource"] = "none";

  if (appStore.appStoreActive) {
    accessTier = "pro";
    accessSource = "app_store";
  } else if (manualComp.manualComp) {
    accessTier = "complimentary";
    accessSource = "manual_comp";
  }

  return {
    ...manualComp,
    ...appStore,
    hasProAccess,
    accessTier,
    accessSource,
  };
}
