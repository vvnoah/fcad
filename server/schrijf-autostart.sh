#!/usr/bin/env bash
# Let the book server (server/schrijf.py) start by itself at login, and reach it from the phone.
# Usage: server/schrijf-autostart.sh        → install + start, prints the set-up link for the phone
#        server/schrijf-autostart.sh off    → stop and remove
#
# Same way as Fern (~/dev/tree/fern-autostart.sh): a systemd *user* service, so no sudo.
# The phone reaches it through Tailscale: https://<laptop>.ts.net/schrijf → 127.0.0.1:8766 on this laptop.
# Check it with:  systemctl --user status schrijf
set -e
cd "$(dirname "$0")"
unit=~/.config/systemd/user/schrijf.service

if [ "$1" = off ]; then
  systemctl --user disable --now schrijf
  rm -f "$unit"; systemctl --user daemon-reload
  tailscale serve --set-path /schrijf off      # take the /schrijf path away again
  exit 0
fi

mkdir -p "$(dirname "$unit")"
cat > "$unit" <<EOF
[Unit]
Description=Schrijf: your books in ~/boeken, for the phone (port 8766)

[Service]
ExecStart=/usr/bin/python3 $PWD/schrijf.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
EOF
# (here <<EOF without quotes: $PWD is filled in now, so the unit knows where schrijf.py is)

systemctl --user daemon-reload
systemctl --user enable --now schrijf
tailscale serve --bg --set-path /schrijf http://127.0.0.1:8766   # --bg: keeps running after this script ends
sleep 2
journalctl --user -u schrijf -n 1 -o cat       # the set-up link with the key: open it once on the phone
