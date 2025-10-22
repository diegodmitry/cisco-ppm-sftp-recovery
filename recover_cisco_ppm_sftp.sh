#!/usr/bin/env bash
set -euo pipefail

# === Valores padrão ===
SFTP_HOST="10.175.245.12"
SFTP_PORT="22"
SFTP_USER="altaiaPPM"
SFTP_PASS="temp_pass"
SFTP_DIR="PPM/csv/export15min"
DAY="20251010"
BASE="/opt/ptin/medrepo/staging/synchronizedRepository/CISCO/MPLS/127.0.0.1"

# === Parse de argumentos ===
while [[ $# -gt 0 ]]; do
  case "$1" in
    --host)
      SFTP_HOST="$2"
      shift 2
      ;;
    --port)
      SFTP_PORT="$2"
      shift 2
      ;;
    --user)
      SFTP_USER="$2"
      shift 2
      ;;
    --pass)
      SFTP_PASS="$2"
      shift 2
      ;;
    --remote-dir)
      SFTP_DIR="$2"
      shift 2
      ;;
    --date)
      DAY="$2"
      shift 2
      ;;
    --local-dir)
      BASE="$2"
      shift 2
      ;;
    --help)
      echo "Uso: $0 [opções]"
      echo ""
      echo "Opções:"
      echo "  --host HOST          Host SFTP (padrão: 10.175.245.12)"
      echo "  --port PORT          Porta SFTP (padrão: 22)"
      echo "  --user USER          Usuário SFTP (padrão: altaiaPPM)"
      echo "  --pass PASS          Senha SFTP (padrão: temp_pass)"
      echo "  --remote-dir DIR     Diretório remoto (padrão: PPM/csv/export15min)"
      echo "  --date YYYYMMDD      Data a recuperar (padrão: 20251010)"
      echo "  --local-dir DIR      Diretório base local (padrão: /opt/ptin/medrepo/...)"
      echo "  --help               Exibe esta ajuda"
      exit 0
      ;;
    *)
      echo "ERRO: Opção desconhecida: $1"
      echo "Use --help para ver as opções disponíveis."
      exit 1
      ;;
  esac
done

DATE_HUMAN="${DAY:0:4}-${DAY:4:2}-${DAY:6:2}"
DEST="${BASE}/${DAY}"

# Logs no mesmo diretório do script
LOGDIR="/home/namf/recovery"
mkdir -p "$LOGDIR"
LOG="${LOGDIR}/cisco_ppm_recovery_${DAY}.log"

# Segurança mínima (grupos com escrita)
umask 002

# Sanidade
if [[ ! -d "$DEST" ]]; then
  echo "ERRO: pasta destino não existe: $DEST" | tee -a "$LOG"
  exit 1
fi

echo "==== $(date '+%F %T') | Início SFTP Cisco PPM ${DAY} ====" | tee -a "$LOG"

# Pré-requisito
if ! command -v lftp >/dev/null 2>&1; then
  echo "ERRO: lftp não instalado. Instale e reexecute." | tee -a "$LOG"
  exit 1
fi

# 1) Listar remoto (SFTP)
REMOTE_LIST=$(lftp -u "${SFTP_USER},${SFTP_PASS}" sftp://"${SFTP_HOST}:${SFTP_PORT}" -e "
set net:max-retries 2; set net:timeout 25;
cd ${SFTP_DIR};
cls -1 --sort=name;
bye" 2>>"$LOG" | sed 's/\r$//')

# 2) Filtrar *.csv.zip do dia (nomes contêm YYYY-MM-DD)
mapfile -t REMOTE_FILES < <(printf "%s\n" "$REMOTE_LIST" \
  | grep -Ei '.zip$' \
  | grep -F "${DATE_HUMAN}" \
  | sort -u)

if [[ ${#REMOTE_FILES[@]} -eq 0 ]]; then
  echo "Aviso: nenhum *.csv.zip do dia ${DATE_HUMAN} em ${SFTP_DIR}." | tee -a "$LOG"
fi

# 3) Determinar faltantes (se já houver .gz com o mesmo prefixo, considera preenchido)
missing=()
for f in "${REMOTE_FILES[@]}"; do
  base="${f%.zip}"
  if [[ ! -f "${DEST}/${f}" && ! -f "${DEST}/${base}.gz" ]]; then
    missing+=("$f")
  fi
done

echo "Remotos: ${#REMOTE_FILES[@]} | Em falta: ${#missing[@]}" | tee -a "$LOG"

# 4) Download dos faltantes
if [[ ${#missing[@]} -gt 0 ]]; then
  TMPDIR="$(mktemp -d /tmp/cisco_ppm_XXXXXX)"
  echo "TMP: $TMPDIR" >> "$LOG"

  lftp -u "${SFTP_USER},${SFTP_PASS}" sftp://"${SFTP_HOST}:${SFTP_PORT}" <<EOF >>"$LOG" 2>&1
set net:max-retries 2
set net:timeout 30
cd ${SFTP_DIR}
mget -O ${TMPDIR} $(printf "'%s' " "${missing[@]}")
bye
EOF

  # garantir perms coerentes
  find "$TMPDIR" -type f -name "*.zip" -exec chmod 664 {} \;
  find "$TMPDIR" -type d -exec chmod 775 {} \;

  echo "Movendo para ${DEST}..." | tee -a "$LOG"
  find "$TMPDIR" -type f -name "*.zip" -print -exec mv -f {} "${DEST}/" \;

  rmdir "$TMPDIR" 2>/dev/null || true
else
  echo "Nada para descarregar para ${DAY}." | tee -a "$LOG"
fi

echo "Conteúdo em ${DEST}: \$(ls -1 ${DEST} | wc -l) ficheiros" | tee -a "$LOG"
echo "==== $(date '+%F %T') | Fim SFTP Cisco PPM ${DAY} ====" | tee -a "$LOG"
