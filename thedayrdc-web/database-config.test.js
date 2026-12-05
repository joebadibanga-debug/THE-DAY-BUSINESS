// Configuration du projet Supabase de test uniquement.
// Cette clé est une publishable key et peut être utilisée côté navigateur.
globalThis.TDB_TEST_DATABASE_CONFIG = Object.freeze({
  enabled: true,
  url: 'https://aerviuozxyyvcxtiuiln.supabase.co',
  publishableKey: 'sb_publishable_qtbnpEtDUUVDofzOXVTwVA_NSItUETT',
});

// Continuité historique : lecture seule de l’ancien catalogue.
globalThis.TDB_LEGACY_DATABASE_CONFIG = Object.freeze({
  url: 'https://lerbxbrtbndnwdewvabi.supabase.co',
  publishableKey: 'sb_publishable_vGOnlJvVa3qbDxdaKjVpJA_cVkwbU-p',
});
