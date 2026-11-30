#!/usr/bin/env bash
# Envia (restaura) um backup .dump do Aurum Bank para um projeto SUPABASE DE TESTE.
# Uso:
#   export SUPABASE_DB_URL='postgresql://postgres.SEUREF:SUA_SENHA@aws-0-REGIAO.pooler.supabase.com:5432/postgres'
#   bash backup/restore_supabase.sh backups/aurum_XXXX.dump
#
# ATENÇÃO: apaga e recria as tabelas do Aurum Bank que já existirem nesse projeto (--clean).
# Use só em projeto de teste, nunca em banco com dados importantes.
set -euo pipefail
ARQ="${1:?informe o arquivo .dump}"
URL="${SUPABASE_DB_URL:?Defina SUPABASE_DB_URL com a string de conexão do Supabase}"
if [ -f "$ARQ.sha256" ]; then sha256sum -c "$ARQ.sha256"; fi          # confere integridade
echo "Destino: $(psql "$URL" -Atc "select current_database()||' @ '||coalesce(inet_server_addr()::text,'conexão local')" 2>/dev/null || echo "$URL" | sed -E 's#://[^@]*@#://***@#')"
if [ "${CONFIRMO:-}" != "sim" ]; then
  read -r -p "Isso vai SUBSTITUIR as tabelas do Aurum Bank nesse projeto. Digite 'sim' para continuar: " R
  [ "$R" = "sim" ] || { echo "Cancelado."; exit 1; }
fi
pg_restore --no-owner --no-privileges --clean --if-exists --schema=public -d "$URL" "$ARQ"
psql "$URL" -Atc "SELECT 'conta: '||COUNT(*) FROM conta; SELECT 'cliente: '||COUNT(*) FROM cliente; SELECT 'transacao: '||COUNT(*) FROM transacao"
echo "Restauração concluída."
