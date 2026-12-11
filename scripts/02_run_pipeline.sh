#!/usr/bin/env bash
# ==============================================================================
# SCRIPT 2: 02_run_pipeline.sh
# Objetivo: Processar automaticamente todas as amostras FASTQ configuradas
#           usando o GetOrganelle, guardando cada amostra na sua subpasta
#           sem sobrepor resultados anteriores e gerando um resumo final.
# ==============================================================================

set -eo pipefail

# 1. DEFINIR CAMINHOS BASE E CARREGAR CONFIGURAÇÃO
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/config.conf"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

erro() {
    echo "[ERRO - $(date '+%Y-%m-%d %H:%M:%S')] $1" >&2
    exit 1
}

if [[ ! -f "$CONFIG_FILE" ]]; then
    erro "Ficheiro de configuração não encontrado em: $CONFIG_FILE"
fi
source "$CONFIG_FILE"

# 2. INICIALIZAR LOG DESTA EXECUÇÃO
LOG_DIR="$PROJECT_DIR/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/pipeline_${TIMESTAMP}.log"

exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================================"
echo " INÍCIO DA PIPELINE GETORGANELLE - $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================================"

# 3. DEFINIR PASTA DE OUTPUT (USA A DO SETUP OU CRIA NOVA PARA NÃO SOBREPOR)
CURRENT_RUN_FILE="$PROJECT_DIR/.current_run"
if [[ -f "$CURRENT_RUN_FILE" ]] && [[ -d "$(cat "$CURRENT_RUN_FILE")" ]]; then
    RUN_DIR="$(cat "$CURRENT_RUN_FILE")"
    # Remove o apontador para que a próxima execução não reutilize a mesma pasta
    rm -f "$CURRENT_RUN_FILE"
else
    RUN_DIR="$PROJECT_DIR/results/run_${TIMESTAMP}"
    mkdir -p "$RUN_DIR"
fi
echo "[INFO] Resultados serão guardados em: $RUN_DIR"

# 4. ATIVAR AMBIENTE CONDA NESTA SUBSHELL
if ! command -v conda &> /dev/null; then
    erro "Conda não encontrado no sistema."
fi

eval "$(conda shell.bash hook)"
if ! conda activate "$CONDA_ENV" 2>/dev/null; then
    erro "Falha ao ativar o ambiente Conda '$CONDA_ENV'."
fi
echo "[INFO] Ambiente Conda ativo: $CONDA_DEFAULT_ENV"

# 5. DETETAR E PROCESSAR TODAS AS AMOSTRAS EM CICLO
FULL_INPUT_DIR="$PROJECT_DIR/$INPUT_DIR"
shopt -s nullglob
R1_FILES=("$FULL_INPUT_DIR"/*"$R1_SUFFIX")
shopt -u nullglob

if [[ ${#R1_FILES[@]} -eq 0 ]]; then
    erro "Nenhuma amostra (*$R1_SUFFIX) encontrada em: $FULL_INPUT_DIR"
fi

SUMMARY_FILE="$RUN_DIR/resumo_execucao.tsv"
echo -e "Amostra\tEstado\tFicheiros_FASTA" > "$SUMMARY_FILE"

TOTAL=${#R1_FILES[@]}
ATUAL=0

for r1 in "${R1_FILES[@]}"; do
    ATUAL=$((ATUAL + 1))
    filename="$(basename "$r1")"
    sample_name="${filename%"$R1_SUFFIX"}"
    r2="$FULL_INPUT_DIR/${sample_name}${R2_SUFFIX}"
    sample_out_dir="$RUN_DIR/$sample_name"

    echo "--------------------------------------------------------"
    echo "[INFO] ($ATUAL/$TOTAL) A processar amostra: $sample_name"

    if [[ ! -s "$r2" ]]; then
        echo "[AVISO] Par R2 em falta para '$sample_name'. A saltar amostra." >&2
        echo -e "${sample_name}\tERRO_R2_EM_FALTA\t0" >> "$SUMMARY_FILE"
        continue
    fi

    if [[ -d "$sample_out_dir" ]]; then
        erro "A pasta de output '$sample_out_dir' já existe. Abortado para não escrever por cima."
    fi

    # Executa o GetOrganelle com os parâmetros definidos no config.conf
    if get_organelle_from_reads.py \
        -1 "$r1" \
        -2 "$r2" \
        -o "$sample_out_dir" \
        -F "$ORGANELLE_TYPE" \
        -t "$THREADS" \
        -R "$ROUNDS"; then

        fasta_count=$(find "$sample_out_dir" -maxdepth 1 -name "*.fasta" | wc -l)
        echo "[OK] Amostra '$sample_name' concluída ($fasta_count ficheiro(s) FASTA gerado(s))."
        echo -e "${sample_name}\tCONCLUIDO\t${fasta_count}" >> "$SUMMARY_FILE"
    else
        echo "[AVISO] Falha ao correr GetOrganelle na amostra '$sample_name'." >&2
        echo -e "${sample_name}\tERRO_EXECUCAO\t0" >> "$SUMMARY_FILE"
    fi
done

echo "========================================================"
echo " PIPELINE CONCLUÍDA - $(date '+%Y-%m-%d %H:%M:%S')"
echo " Resumo guardado em: $SUMMARY_FILE"
echo "========================================================"
cat "$SUMMARY_FILE"

echo ""
echo "--- Conteúdo do ficheiro de log ($LOG_FILE) ---"
cat "$LOG_FILE"
