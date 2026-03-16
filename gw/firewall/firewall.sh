#!/bin/bash
set -x

# Activamos el IP forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# Borrar todas las tablas y reiniciar contadores
iptables -F
iptables -t nat -F
iptables -Z
iptables -t nat -Z

# POLÍTICAS POR DEFECTO
iptables -P INPUT ACCEPT
iptables -P OUTPUT ACCEPT
iptables -P FORWARD ACCEPT


# R1. Permitir que todas las máquinas salgan al exterior haciendo SNAT
iptables -t nat -A POSTROUTING -s 172.1.$N.0/24 -o eth0 -j MASQUERADE
# También la salida a nuestra wan falsa 203.0.113.0/24
iptables -t nat -A POSTROUTING -s 172.1.$N.0/24 -o eth1 -j MASQUERADE

# R2. Permitir acceso desde la WAN acceso a www a través del 80 haciendo port forwarding
iptables -t nat -A PREROUTING -i eth1 -p tcp --dport 80  -j DNAT --to-destination 172.1.$N.3:80
