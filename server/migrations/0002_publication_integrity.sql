-- Deux envois simultanés du même rapport ne créent qu'une publication en ligne.
CREATE UNIQUE INDEX reports_live_sha ON reports (license_id, sha256) WHERE status = 'published';

-- Commandes remboursées : une clé ou un abonnement reçu ensuite pour la même commande est ignoré.
CREATE TABLE revoked_orders (
  order_ref TEXT PRIMARY KEY,
  revoked_at TEXT NOT NULL
);
