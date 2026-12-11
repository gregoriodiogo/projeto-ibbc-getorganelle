#!/usr/bin/env bash
# ==============================================================================
# SCRIPT 3: 03_menu.sh
# Objetivo: Menu interativo central para executar os scripts, consultar ou
#           editar o ficheiro de configuração, visualizar logs, inspecionar
#           o código dos scripts e verificar os resultados gerados.
# ==============================================================================

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$PROJECT_DIR/scripts"
CONFIG_FILE="$PROJECT_DIR/config/config.conf"
LOGS_DIR="$PROJECT_DIR/logs"
RESULTS_DIR="$PROJECT_DIR/results"

pausa() {
    echo ""
    read -rp "Prime ENTER para voltar ao menu..." _
}

while true; do
    clear
    echo "========================================================"
    echo "       MENU PRINCIPAL - PROJETO IBBC (GetOrganelle)"
    echo "========================================================"
    echo " Diretório do projeto: $PROJECT_DIR"
    echo "--------------------------------------------------------"
    echo " 1) Executar Script 1 - Setup e validação (01_setup.sh)"
    echo " 2) Executar Script 2 - Pipeline completa (02_run_pipeline.sh)"
    echo " 3) Executar tudo seguido (Setup + Pipeline)"
    echo " 4) Ver ou editar configurações (config/config.conf)"
    echo " 5) Consultar ficheiros de log (logs/)"
    echo " 6) Consultar resultados e resumos (results/)"
    echo " 7) Ver código dos scripts (01, 02 e 03)"
    echo " 0) Sair"
    echo "========================================================"
    read -rp "Escolhe uma opção [0-7]: " opcao
    echo ""

    case "$opcao" in
        1)
            "$SCRIPTS_DIR/01_setup.sh"
            pausa
            ;;
        2)
            "$SCRIPTS_DIR/02_run_pipeline.sh"
            pausa
            ;;
        3)
            "$SCRIPTS_DIR/01_setup.sh" && "$SCRIPTS_DIR/02_run_pipeline.sh"
            pausa
            ;;
        4)
            echo "--- Configuração atual ($CONFIG_FILE) ---"
            if [[ -f "$CONFIG_FILE" ]]; then
                cat "$CONFIG_FILE"
                echo ""
                read -rp "Queres editar o ficheiro agora com o nano? (s/N): " editar
                if [[ "$editar" =~ ^[sS]$ ]]; then
                    nano "$CONFIG_FILE"
                fi
            else
                echo "[ERRO] Ficheiro config.conf não encontrado."
            fi
            pausa
            ;;
        5)
            echo "--- Ficheiros de log disponíveis ---"
            if [[ -d "$LOGS_DIR" ]] && [[ -n "$(ls -A "$LOGS_DIR" 2>/dev/null)" ]]; then
                ls -lht "$LOGS_DIR"
                echo ""
                ULTIMO_LOG="$(ls -t "$LOGS_DIR"/*.log 2>/dev/null | head -n 1)"
                if [[ -n "$ULTIMO_LOG" ]]; then
                    echo "--- Último log ($ULTIMO_LOG) ---"
                    cat "$ULTIMO_LOG"
                fi
            else
                echo "Ainda não existem ficheiros de log."
            fi
            pausa
            ;;
        6)
            echo "--- Execuções guardadas em $RESULTS_DIR ---"
            if [[ -d "$RESULTS_DIR" ]] && [[ -n "$(ls -A "$RESULTS_DIR" 2>/dev/null)" ]]; then
                ls -lht "$RESULTS_DIR"
                echo ""
                echo "--- Resumos de execução encontrados ---"
                find "$RESULTS_DIR" -name "resumo_execucao.tsv" -exec head -n 50 {} +
            else
                echo "Ainda não existem resultados gerados."
            fi
            pausa
            ;;
        7)
            echo "Qual script queres visualizar?"
            echo "  a) 01_setup.sh"
            echo "  b) 02_run_pipeline.sh"
            echo "  c) 03_menu.sh"
            read -rp "Opção [a/b/c]: " escolha_script
            echo ""
            case "$escolha_script" in
                a|A) cat -n "$SCRIPTS_DIR/01_setup.sh" ;;
                b|B) cat -n "$SCRIPTS_DIR/02_run_pipeline.sh" ;;
                c|C) cat -n "$SCRIPTS_DIR/03_menu.sh" ;;
                *) echo "Opção inválida." ;;
            esac
            pausa
            ;;
        0)
            echo "A sair do menu. Até já!"
            exit 0
            ;;
        *)
            echo "[AVISO] Opção inválida. Escolhe um número entre 0 e 7."
            sleep 1
            ;;
    esac
done
