#!/bin/sh

# farm isolation
nft add chain inet fw4 farm_isolation 2>/dev/null
nft flush chain inet fw4 farm_isolation 2>/dev/null

for s in $(seq 101 130); do
    for d in $(seq 101 130); do
        [ "$s" = "$d" ] && continue
        nft add rule inet fw4 farm_isolation ip saddr 192.168.$s.0/24 ip daddr 192.168.$d.0/24 drop comment "farm_isolation"
    done
done

# farm killswitch
nft add chain inet fw4 farm_if_killswitch 2>/dev/null
nft flush chain inet fw4 farm_if_killswitch 2>/dev/null

for i in $(seq 1 30); do
    nft add rule inet fw4 farm_if_killswitch iifname "eth$i" ip daddr 192.168.0.10 accept comment "farm_allow_192.168.0.10"
    nft add rule inet fw4 farm_if_killswitch iifname "eth$i" ip daddr 192.168.0.209 accept comment "farm_allow_192.168.0.209"
    nft add rule inet fw4 farm_if_killswitch iifname "eth$i" ip daddr 192.168.0.113 accept comment "farm_allow_192.168.0.113"
    nft add rule inet fw4 farm_if_killswitch iifname "eth$i" oifname "br-lan" drop comment "farm_if_killswitch"
done

# remove old jumps
nft -a list chain inet fw4 forward 2>/dev/null | grep 'jump farm_isolation' | sed -n 's/.*# handle \([0-9]\+\)$/\1/p' | while read h; do
    nft delete rule inet fw4 forward handle "$h"
done

nft -a list chain inet fw4 forward 2>/dev/null | grep 'jump farm_if_killswitch' | sed -n 's/.*# handle \([0-9]\+\)$/\1/p' | while read h; do
    nft delete rule inet fw4 forward handle "$h"
done

# insert in correct order
nft insert rule inet fw4 forward index 2 jump farm_isolation
nft insert rule inet fw4 forward index 3 jump farm_if_killswitch
