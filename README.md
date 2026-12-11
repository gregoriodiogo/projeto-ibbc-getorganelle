# Pipeline Automatizada de Montagem de Genomas Mitocondriais (GetOrganelle)

Projeto desenvolvido no âmbito de **IBBC** para automatizar a validação, montagem *de novo* de genomas mitocondriais (`animal_mt`) e registo de logs em lote para múltiplas amostras *paired-end* (FASTQ).

## Estrutura do Projeto

projeto_ibbc/
├── config/
│   └── config.conf          # Parâmetros editáveis (ambiente, pastas, threads, rounds)
├── data/
│   └── raw/                 # Ficheiros de entrada (*_R1.fastq.gz e *_R2.fastq.gz)
├── logs/                    # Registos detalhados de cada execução com data e hora
├── results/                 # Pastas isoladas por corrida (run_AAAAMMDD_HHMMSS/)
├── scripts/
│   ├── 01_setup.sh          # Validação de inputs, ambiente Conda e criação de pastas
│   ├── 02_run_pipeline.sh   # Execução em ciclo do GetOrganelle e tabela resumo
│   └── 03_menu.sh           # Menu interativo para operar todo o projeto
├── environment.yml          # Definição do ambiente Conda utilizado
└── README.md


## Requisitos e Ambiente Conda

A pipeline utiliza o ambiente Conda **`organelle`** (com `getorganelle`, `bowtie2`, `spades` e `blast`).

* **Ativação automática:** Os scripts ativam o ambiente internamente através de `eval "$(conda shell.bash hook)"` e `conda activate "$CONDA_ENV"` usando o nome definido em `config/config.conf`.
* **Recriação do ambiente (caso necessário):**
  ```bash
  conda env create -f environment.yml
  ```

## Como Alterar Parâmetros e Evitar Sobreposição de Resultados

* **Alterar parâmetros:** Todas as variáveis configuráveis (`CONDA_ENV`, `INPUT_DIR`, `ORGANELLE_TYPE`, `THREADS`, `ROUNDS`) estão centralizadas em `config/config.conf`. Não é necessário alterar o código dos scripts para mudar parâmetros ou adicionar novas amostras.
* **Sem escrita por cima (*no-overwrite*):** Cada execução gera automaticamente uma pasta única identificada por data e hora (`results/run_AAAAMMDD_HHMMSS/`) e cria uma subpasta individual por amostra, preservando intactas todas as corridas anteriores.

## Como Executar

1. Dar permissões de execução aos scripts (apenas na primeira vez):
   ```bash
   chmod +x scripts/*.sh
   ```
2. Iniciar o menu interativo principal:
   ```bash
   ./scripts/03_menu.sh
   ```
3. Ou correr diretamente via linha de comandos:
   ```bash
   ./scripts/01_setup.sh && ./scripts/02_run_pipeline.sh
   ```
