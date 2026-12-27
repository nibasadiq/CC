#!/usr/bin/env bash
# Run on the Nginx instance: bash health-check.sh <web1-ip> <web2-ip> <web3-ip>
set -u
[ "$#" -eq 3 ] || { echo "Usage: $0 web1_ip web2_ip web3_ip"; exit 1; }
log="$HOME/backend-health.log"
names=(web-1 web-2 web-3)
ips=("$@")
last=(UP UP UP)

while true; do
  for i in 0 1 2; do
    now=$(date '+%F %T')
    if curl -fsS --max-time 5 -o /dev/null "http://${ips[$i]}/" 2>/dev/null; then
      state=UP
      msg="$now ${names[$i]} ${ips[$i]} UP"
      [ "${last[$i]}" = DOWN ] && msg="$msg (RECOVERED)"
    else
      state=DOWN
      msg="$now ALERT ${names[$i]} ${ips[$i]} DOWN"
      logger -p user.err "$msg"
    fi
    echo "$msg" | tee -a "$log"
    last[$i]=$state
  done
  sleep 30
done
