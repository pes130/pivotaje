#!/usr/bin/env bash

# El script se detiene si hay errores
set -e
export DEBIAN_FRONTEND=noninteractive
echo "########################################"
echo " Aprovisionando Gateway "
echo "########################################"
echo "-----------------"
echo "Actualizando repositorios"
apt-get update -y && apt-get autoremove -y
apt-get install -y net-tools iputils-ping curl tcpdump nmap

# Cambiamos la contraseña de vagrant a algo aleatorio e impronunciable
NUEVA_PASS_VAGRANT=$(cat /proc/sys/kernel/random/uuid)
echo "vagrant:$NUEVA_PASS_VAGRANT" | chpasswd

# Modificamos el config de SSH
sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Reiniciamos el servicio
systemctl restart ssh

echo "Gateway configurado"