#!/usr/bin/env bash
# Backup do banco do Aurum Bank que está no SUPABASE (ou em qualquer Postgres, via URL).
# Uso:
#   export SUPABASE_DB_URL='postgresql://postgres.SEUREF:SUA_SENHA@aws-0-REGIAO.pooler.supabase.com:5432/postgres'
#   bash backup/backup_supabase.sh
#
# Onde pegar a URL: painel do Supabase > botão "Connect" > "Session pooler" (funciona em redes IPv4).
# Troque [YOUR-PASSWORD] pela senha do banco. NUNCA coloque a senha dentro de um arquivo do projeto.
# Requisito: pg_dump instalado, com versão IGUAL OU MAIOR que a do Supabase (veja "Versão" abaixo).
set -euo pipefail
URL="${SUPABASE_DB_URL:?Defina SUPABASE_DB_URL com a string de conexão do Supabase}"
BACKUP_DIR="${BACKUP_DIR:-./backups}"
RETENCAO_DIAS="${RETENCAO_DIAS:-7}"
mkdir -p "$BACKUP_DIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
ARQ="$BACKUP_DIR/aurum_supabase_${STAMP}.dump"

# Versão: pg_dump mais antigo que o servidor recusa o backup ("server version mismatch").
SRV="$(psql "$URL" -Atc "SHOW server_version_num" | cut -c1-2)"          # ex.: 15 ou 17
CLI="$(pg_dump --version | sed -E 's/[^0-9]*([0-9]+).*/\1/')"
if [ "$CLI" -lt "$SRV" ]; then
  echo "ERRO: seu pg_dump é versão $CLI e o servidor é $SRV. Instale o PostgreSQL $SRV (ou superior) e tente de novo." >&2
  exit 1
fi

# Só o schema public (as tabelas do Aurum Bank). --no-owner/--no-privileges evitam erros com papéis do Supabase.
pg_dump -Fc --schema=public --no-owner --no-privileges -d "$URL" -f "$ARQ"
pg_dump --schema-only --schema=public --no-owner --no-privileges -d "$URL" -f "$BACKUP_DIR/aurum_supabase_${STAMP}_schema.sql"
sha256sum "$ARQ" > "$ARQ.sha256"
pg_restore --list "$ARQ" > /dev/null                      # confere se o arquivo é legível

find "$BACKUP_DIR" -name "aurum_supabase_*" -mtime +"$RETENCAO_DIAS" -delete
echo "Backup OK: $ARQ ($(du -h "$ARQ" | cut -f1))"
