#!/bin/sh
set -e
require-installed net-firewall/nftables
git clone https://github.com/shimarin/lateral-hoihoi.git /tmp/lateral-hoihoi
cp /tmp/lateral-hoihoi/lateral_hoihoi.py /usr/bin/lateral-hoihoi
chmod +x /usr/bin/lateral-hoihoi
cp /tmp/lateral-hoihoi/lateral-hoihoi.conf.example /etc/lateral-hoihoi.conf
chmod 600 /etc/lateral-hoihoi.conf
# 共有イメージ用ベースライン(汎用除外のみ)をリポジトリからそのまま置く。
# インスタンス固有のサービス除外は各インスタンスのデータパーティション上で
# 同ファイルを編集してカスタマイズする(ファイル内のコメントを参照)。
mkdir -p /etc/nftables/rules
cp /tmp/lateral-hoihoi/nftables.coexist.example.nft /etc/nftables/rules/lateral-hoihoi.nft
cat <<EOF > /usr/lib/systemd/system/lateral-hoihoi.service
[Unit]
Description=lateral-hoihoi lateral movement trap daemon
After=network-online.target nftables.service
Wants=network-online.target
After=nftables.service

[Service]
Type=simple
ExecStart=/usr/bin/lateral-hoihoi --config /etc/lateral-hoihoi.conf
Restart=on-failure
RestartSec=5

NoNewPrivileges=true

ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
ProtectControlGroups=true
ProtectKernelModules=true
ProtectKernelTunables=true
RestrictAddressFamilies=AF_NETLINK AF_INET AF_INET6 AF_UNIX
RestrictNamespaces=true
MemoryDenyWriteExecute=true

[Install]
WantedBy=multi-user.target
EOF
