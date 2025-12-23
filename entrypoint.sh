#!/usr/bin/env bash
set -euo pipefail

BASEDIR="${CGP_BASEDIR:-/var/CommuniGate}"

echo "[INFO] Hostname: $(hostname)"
echo "[INFO] Base dir: $BASEDIR"

mkdir -p "$BASEDIR" "$BASEDIR/Logs"

# 1) Если есть Startup в /opt - попробуем (даже если без +x)
if [ -f /opt/CommuniGate/Startup ]; then
  echo "[INFO] Found /opt/CommuniGate/Startup"
  chmod +x /opt/CommuniGate/Startup 2>/dev/null || true
  /opt/CommuniGate/Startup start || true
fi

# 2) Если Startup не найден/не помог — запускаем команду из systemd unit (без systemd)
UNIT=""
for u in \
  /usr/lib/systemd/system/CommuniGate.service \
  /lib/systemd/system/CommuniGate.service \
  /etc/systemd/system/CommuniGate.service
do
  if [ -f "$u" ]; then UNIT="$u"; break; fi
done

if [ -z "$UNIT" ]; then
  echo "[ERROR] Не найден CommuniGate.service. Что есть в /opt/CommuniGate:"
  ls -la /opt/CommuniGate || true
  exit 10
fi

EXEC_START="$(awk -F= '/^ExecStart=/{print $2; exit}' "$UNIT" | xargs || true)"
if [ -z "$EXEC_START" ]; then
  echo "[ERROR] В unit-файле нет ExecStart=. Содержимое:"
  sed -n '1,200p' "$UNIT"
  exit 11
fi

echo "[INFO] Using unit: $UNIT"
echo "[INFO] ExecStart: $EXEC_START"

# Подменим базовую директорию, если unit использует стандартную /var/CommuniGate
# (безопасно: просто заменим в строке, если встречается)
EXEC_START="${EXEC_START//\/var\/CommuniGate/$BASEDIR}"

# Запускаем
bash -lc "$EXEC_START" || true

# Дальше держим контейнер живым и ждём WebAdmin
for i in $(seq 1 60); do
  if nc -z 127.0.0.1 8010 >/dev/null 2>&1; then
    echo "[INFO] WebAdmin is up on 8010"
    break
  fi
  sleep 1
done

for f in "$BASEDIR/Logs/System.log" "$BASEDIR/Logs/Log.txt"; do
  if [ -f "$f" ]; then
    echo "[INFO] Tailing $f"
    exec tail -F "$f"
  fi
done

echo "[INFO] No log file yet. Keeping container running."
exec tail -f /dev/null
