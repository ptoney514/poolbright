import {
  pgTable,
  uuid,
  text,
  integer,
  doublePrecision,
  boolean,
  timestamp,
  jsonb,
  index,
} from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: uuid("id").primaryKey().defaultRandom(),
  appleUserId: text("apple_user_id").unique(),
  email: text("email").unique(),
  displayName: text("display_name"),
  manualComp: boolean("manual_comp").notNull().default(false),
  manualCompReason: text("manual_comp_reason"),
  manualCompExpiresAt: timestamp("manual_comp_expires_at", { withTimezone: true }),
  passwordHash: text("password_hash"),
  passwordUpdatedAt: timestamp("password_updated_at", { withTimezone: true }),
  resetTokenHash: text("reset_token_hash"),
  resetTokenExpiresAt: timestamp("reset_token_expires_at", { withTimezone: true }),
  appStoreOriginalTransactionId: text("app_store_original_transaction_id"),
  appStoreProductId: text("app_store_product_id"),
  appStoreExpiresAt: timestamp("app_store_expires_at", { withTimezone: true }),
  appStoreEnvironment: text("app_store_environment"),
  appStoreLastVerifiedAt: timestamp("app_store_last_verified_at", { withTimezone: true }),
  createdAt: timestamp("created_at", { withTimezone: true }).defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow(),
});

export const refreshTokens = pgTable(
  "refresh_tokens",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    tokenHash: text("token_hash").notNull().unique(),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
    revokedAt: timestamp("revoked_at", { withTimezone: true }),
    replacedByTokenHash: text("replaced_by_token_hash"),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow(),
  },
  (table) => [
    index("idx_refresh_tokens_user_id").on(table.userId),
    index("idx_refresh_tokens_expires_at").on(table.expiresAt),
  ]
);

export const revokedAccessTokens = pgTable(
  "revoked_access_tokens",
  {
    jti: text("jti").primaryKey(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
    revokedAt: timestamp("revoked_at", { withTimezone: true }).defaultNow(),
  },
  (table) => [
    index("idx_revoked_access_tokens_user_id").on(table.userId),
    index("idx_revoked_access_tokens_expires_at").on(table.expiresAt),
  ]
);

export const pools = pgTable(
  "pools",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    userId: uuid("user_id")
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    name: text("name").notNull(),
    volumeGallons: integer("volume_gallons").notNull(),
    poolType: text("pool_type").notNull().default("inground"),
    surfaceType: text("surface_type").notNull().default("plaster"),
    sanitizerType: text("sanitizer_type").notNull().default("chlorine"),
    locationZip: text("location_zip"),
    locationCity: text("location_city"),
    locationState: text("location_state"),
    locationLat: doublePrecision("location_lat"),
    locationLon: doublePrecision("location_lon"),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow(),
  },
  (table) => [index("idx_pools_user_id").on(table.userId)]
);

export const readings = pgTable(
  "readings",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    poolId: uuid("pool_id")
      .notNull()
      .references(() => pools.id, { onDelete: "cascade" }),
    fc: doublePrecision("fc"),
    ph: doublePrecision("ph"),
    ta: doublePrecision("ta"),
    cya: doublePrecision("cya"),
    ch: doublePrecision("ch"),
    tempF: doublePrecision("temp_f"),
    waterClarity: text("water_clarity"),
    dosageOutput: jsonb("dosage_output"),
    userRating: integer("user_rating"),
    userFeedback: text("user_feedback"),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow(),
    updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow(),
  },
  (table) => [
    index("idx_readings_pool_id").on(table.poolId),
    index("idx_readings_created_at").on(table.createdAt),
    index("idx_readings_pool_created").on(table.poolId, table.createdAt),
  ]
);

export const promptVersions = pgTable("prompt_versions", {
  id: uuid("id").primaryKey().defaultRandom(),
  version: text("version").notNull().unique(),
  promptText: text("prompt_text").notNull(),
  isActive: boolean("is_active").default(false),
  createdAt: timestamp("created_at", { withTimezone: true }).defaultNow(),
});
