#!/usr/bin/env bash
# ==============================================================================
# SCRIPT 1: 01_setup.sh
# Objetivo: Definir endereço do projeto, iniciar log com data/hora, criar
#           diretórios únicos (sem overwrite), validar N pares de amostras e
#           verificar o ambiente Conda.
# ==============================================================================

set -eo pipefail

# 1. DEFINIR ENDEREÇO BASE DO PROJETO
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/config.conf"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

erro() {
    echo "[ERRO - $(date '+%Y-%m-%d %H:%M:%S')] $1" >&2
    exit 1
}

# 2. INICIALIZAR DIRETÓRIO E FICHEIRO DE LOG COM DATA E HORA
LOG_DIR="$PROJECT_DIR/logs"
mkdir -p "$LOG_DIR" || erro "Não foi possível criar a pasta de logs em $LOG_DIR."
LOG_FILE="$LOG_DIR/setup_${TIMESTAMP}.log"

exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================================"
echo " INÍCIO DO SETUP DO PROJETO - $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================================"
echo "[INFO] Endereço raiz do projeto: $PROJECT_DIR"

# 3. CARREGAR FICHEIRO DE CONFIGURAÇÃO
if [[ ! -f "$CONFIG_FILE" ]]; then
    erro "Ficheiro de configuração não encontrado em: $CONFIG_FILE"
fi
source "$CONFIG_FILE"
echo "[INFO] Configuração carregada de: $CONFIG_FILE"

# 4. CRIAR DIRETÓRIOS E PASTA ÚNICA PARA ESTA CORRIDA (EVITA OVERWRITE)
mkdir -p "$PROJECT_DIR/results" || erro "Falha ao criar a pasta results."

RUN_DIR="$PROJECT_DIR/results/run_${TIMESTAMP}"
mkdir -p "$RUN_DIR" || erro "Falha ao criar pasta da execução em $RUN_DIR."

echo "$RUN_DIR" > "$PROJECT_DIR/.current_run"
echo "[INFO] Pasta de output criada para esta corrida: $RUN_DIR"

# 5. VALIDAR PASTA DE ENTRADA E DETETAR TODAS AS AMOSTRAS (2 OU 100)
FULL_INPUT_DIR="$PROJECT_DIR/$INPUT_DIR"
if [[ ! -d "$FULL_INPUT_DIR" ]]; then
    erro "Pasta de entrada não encontrada: $FULL_INPUT_DIR"
fi

shopt -s nullglob
R1_FILES=("$FULL_INPUT_DIR"/*"$R1_SUFFIX")
shopt -u nullglob

if [[ ${#R1_FILES[@]} -eq 0 ]]; then
    erro "Nenhuma amostra (*$R1_SUFFIX) encontrada em: $FULL_INPUT_DIR"
fi

SAMPLE_COUNT=0
for r1 in "${R1_FILES[@]}"; do
    filename="$(basename "$r1")"
    sample_name="${filename%"$R1_SUFFIX"}"
    r2="$FULL_INPUT_DIR/${sample_name}${R2_SUFFIX}"

    if [[ ! -s "$r1" ]]; then
        erro "Ficheiro R1 vazio ou atalho partido: $r1"
    fi
    if [[ ! -s "$r2" ]]; then
        erro "Par R2 em falta ou vazio para a amostra '$sample_name': esperado $r2"
    fi

    echo "[OK] Amostra validada: $sample_name (R1 e R2 prontos)"
    SAMPLE_COUNT=$((SAMPLE_COUNT + 1))
done
echo "[INFO] Total de amostras válidas detetadas: $SAMPLE_COUNT"

# 6. ATIVAR E VALIDAR O AMBIENTE CONDA
if ! command -v conda &> /dev/null; then
    erro "Conda não encontrado no sistema."
fi

eval "$(conda shell.bash hook)"
if ! conda activate "$CONDA_ENV" 2>/dev/null; then
    erro "Falha ao ativar o ambiente Conda '$CONDA_ENV'. Verifica com 'conda env list'."
fi
echo "[INFO] Ambiente Conda ativo: $CONDA_DEFAULT_ENV"

if ! command -v get_organelle_from_reads.py &> /dev/null; then
    erro "O executável 'get_organelle_from_reads.py' não foi encontrado no ambiente '$CONDA_ENV'."
fi
echo "[INFO] Ferramenta verificada: $(command -v get_organelle_from_reads.py)"

echo "========================================================"
echo " SETUP CONCLUÍDO COM SUCESSO"
echo "========================================================"

# 7. MOSTRAR O FICHEIRO DE LOG NO FINAL
echo ""
echo "--- Conteúdo do ficheiro de log ($LOG_FILE) ---"
cat "$LOG_FILE"
