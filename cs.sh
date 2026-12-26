#!/usr/bin/env bash
set -euo pipefail

echo "========================================="
echo "  Gestao Carmelo - Validacao Interna"
echo "========================================="

echo ""
echo "[1/4] Verificando servico PostgreSQL (porta 5432)..."
if command -v pg_isready >/dev/null 2>&1; then
  if ! pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
    echo "ERRO: PostgreSQL nao esta respondendo na porta 5432."
    echo "Suba o container Docker antes de rodar os testes."
    exit 1
  fi
  echo "OK: PostgreSQL acessivel."
else
  echo "AVISO: 'pg_isready' nao encontrado. Seguindo para os checks do Mix..."
fi

echo ""
echo "[2/4] Verificando formatacao do codigo (mix format --check-formatted)..."
mix format --check-formatted
echo "OK: Formatacao em dia."

echo ""
echo "[3/4] Compilando sem warnings (mix compile --warnings-as-errors)..."
mix compile --warnings-as-errors
echo "OK: Compilacao limpa."

echo ""
echo "[4/4] Executando testes internos (mix test)..."
mix test
echo "OK: Todos os testes passaram."

echo ""
echo "========================================="
echo "  VALIDACAO CONCLUIDA COM SUCESSO!"
echo "========================================="
