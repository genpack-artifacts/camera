#!/bin/sh
set -e
require-installed net-firewall/nftables
git clone https://github.com/shimarin/lateral-hoihoi.git /tmp/lateral-hoihoi
cp /tmp/lateral-hoihoi/lateral_hoihoi.py /usr/bin/lateral-hoihoi
chmod +x /usr/bin/lateral-hoihoi
cp /tmp/lateral-hoihoi/lateral-hoihoi.conf.example /etc/lateral-hoihoi.conf
chmod 600 /etc/lateral-hoihoi.conf
mkdir -p /etc/nftables/rules
cat <<EOF > /etc/nftables/rules/lateral-hoihoi.nft
# from main.nft, include "/etc/nftables/rules/lateral-hoihoi.nft"
table inet lateral_hoihoi {
    chain input {
        type filter hook input priority -10; policy accept;
        ct state established,related accept
        iifname "lo" accept
        tcp dport { 22 } accept
        # ICMPv6 Neighbor/Router Discovery is required for IPv6 to work, so keep it
        # out of the trap. Unicast NS (NUD) and NA replies arrive as unicast, so
        # exclude these types explicitly.
        icmpv6 type { nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit, nd-router-advert } accept
        # Also pass ICMPv6 error types (PMTUD etc.) for IPv6 health; not a meaningful trap signal.
        icmpv6 type { destination-unreachable, packet-too-big, time-exceeded, parameter-problem } accept
        fib daddr type local meta pkttype unicast \
            log group 5 prefix "hoihoi: " snaplen 128
    }
}
EOF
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
