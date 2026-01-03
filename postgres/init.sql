-- =========================================
-- JACC Licencias API - init.sql (PostgreSQL)
-- Esquema por dispositivo: UNIQUE(producto, device_id)
-- Idempotencia por intermediario (Stripe/MP)
-- =========================================

BEGIN;

CREATE TABLE IF NOT EXISTS licencias (
  licencia              TEXT PRIMARY KEY,
  producto              TEXT NOT NULL DEFAULT '',

  apellido_paterno      TEXT NOT NULL DEFAULT '',
  apellido_materno      TEXT NOT NULL DEFAULT '',
  nombres               TEXT NOT NULL DEFAULT '',

  rfc                   VARCHAR(13) NOT NULL DEFAULT '',
  curp                  VARCHAR(18) NOT NULL DEFAULT '',

  empresa               TEXT NOT NULL DEFAULT '',
  telefono              TEXT NOT NULL DEFAULT '',
  email                 TEXT NOT NULL DEFAULT '',

  costo                 NUMERIC(10,2) NOT NULL DEFAULT 0.0,
  moneda                TEXT NOT NULL DEFAULT 'MXN',
  medio_pago            TEXT NOT NULL DEFAULT '',

  -- Id de transacción:
  -- Stripe: payment_intent o session_id
  -- MercadoPago: payment_id
  intermediario         TEXT NOT NULL DEFAULT '',

  concepto              TEXT NOT NULL DEFAULT '',
  referencia_pago       TEXT NOT NULL DEFAULT '',
  banco                 TEXT NOT NULL DEFAULT '',
  cuenta                TEXT NOT NULL DEFAULT '',

  fecha_compra          TIMESTAMPTZ NULL,
  fecha_instalacion     TIMESTAMPTZ NULL,

  dispositivo           TEXT NOT NULL DEFAULT '',
  device_id             TEXT NOT NULL,

  notas                 TEXT NOT NULL DEFAULT '',
  activa                BOOLEAN NOT NULL DEFAULT TRUE,
  total_veces_activado  INT NOT NULL DEFAULT 0,
  ultima_vez_uso        TIMESTAMPTZ NULL,

  historial_usos        JSONB NOT NULL DEFAULT '[]'::jsonb,

  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Unicidad por dispositivo y producto
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'uq_licencias_producto_device'
  ) THEN
    ALTER TABLE licencias
      ADD CONSTRAINT uq_licencias_producto_device UNIQUE (producto, device_id);
  END IF;
END $$;

-- Idempotencia por pago (evita duplicados por reintentos de webhook)
-- Solo aplica si intermediario no es vacío
CREATE UNIQUE INDEX IF NOT EXISTS uq_licencias_intermediario
ON licencias(intermediario)
WHERE intermediario <> '';

-- Índices
CREATE INDEX IF NOT EXISTS idx_licencias_device_id ON licencias(device_id);
CREATE INDEX IF NOT EXISTS idx_licencias_producto ON licencias(producto);
CREATE INDEX IF NOT EXISTS idx_licencias_activa ON licencias(activa);

-- updated_at automático
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger WHERE tgname = 'trg_licencias_updated_at'
  ) THEN
    CREATE TRIGGER trg_licencias_updated_at
    BEFORE UPDATE ON licencias
    FOR EACH ROW
    EXECUTE FUNCTION set_updated_at();
  END IF;
END $$;

COMMIT;
