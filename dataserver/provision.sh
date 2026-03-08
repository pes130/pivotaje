#!/usr/bin/env bash

# El script se detiene si hay errores
set -xe
export DEBIAN_FRONTEND=noninteractive
echo "########################################"
echo " Aprovisionando Data-server "
echo "########################################"
echo "-----------------"
echo "Actualizando repositorios"
apt-get update -y
apt-get install -y net-tools iputils-ping curl tcpdump nmap samba mysql-server-8.0
apt-get autoremove -y

echo "Instalación finalizada - Comenzamos configuración"

# 2. Configuración de Usuario y SSH
# Creamos un usuario "dbadmin" que es el que ha cometido el error
useradd -m -s /bin/bash dbadmin
PASS_DBADMIN=$(cat /proc/sys/kernel/random/uuid)
echo "dbadmin:$PASS_DBADMIN" | chpasswd

# Generamos claves SSH para dbadmin
mkdir -p /home/dbadmin/.ssh
ssh-keygen -t rsa -b 2048 -f /home/dbadmin/.ssh/id_rsa -N ""
cp /home/dbadmin/.ssh/id_rsa.pub /home/dbadmin/.ssh/authorized_keys
chown -R dbadmin:dbadmin /home/dbadmin/.ssh
chmod 700 /home/dbadmin/.ssh
chmod 600 /home/dbadmin/.ssh/*

# 3. Configuración de SMB (Null Session permitida)
# Creamos la carpeta del share
mkdir -p /srv/smb/publico
chown -R nobody:nogroup /srv/smb/publico

# El "regalito": La clave privada de dbadmin en el share público
cp /home/dbadmin/.ssh/id_rsa /srv/smb/publico/id_rsa_backup
chown nobody:nogroup /srv/smb/publico/id_rsa_backup

# Configuramos Samba para permitir acceso de invitado sin contraseña
cat <<EOF > /etc/samba/smb.conf
[global]
   workgroup = WORKGROUP
   server string = Servidor de Datos
   security = user
   map to guest = Bad User
   # Importante para permitir sesiones nulas en versiones modernas
   restrict anonymous = 0
   guest account = nobody

[Publico]
   path = /srv/smb/publico
   browseable = yes
   read only = yes
   guest ok = yes
   public = yes
EOF

systemctl restart smbd

# Otro despiste... para acceder a la BD
cat <<EOF > /home/dbadmin/.my.cnf
[client]
user=dbadmin
password=$PASS_DBADMIN
EOF
chown dbadmin:dbadmin /home/dbadmin/.my.cnf
chmod 600 /home/dbadmin/.my.cnf

# 4. Configuración de MySQL
# Creamos una base de datos con "información sensible"
mysql -e "CREATE DATABASE confidencial;"
mysql -e "CREATE TABLE confidencial.clientes (id INT AUTO_INCREMENT PRIMARY KEY, nombre VARCHAR(100), tarjeta_credito VARCHAR(20));"
mysql -e "INSERT INTO confidencial.clientes (nombre, tarjeta_credito) VALUES ('Eduardo Tapia', '1234-5678-9012-3456'), ('José Luís Martínez', '9876-5432-1098-7654'), ('José Juan Sánchez', '3875-4123-3321-4545'), ('Francisco Muñoz', '1234-8974-5212-1111'), ('Juan Pedro', '4876-5432-2345-3211'), ('Pablo', '9876-5432-1098-7654');"

# Creamos el usuario dbadmin en MySQL con permisos totales
mysql -e "CREATE USER 'dbadmin'@'localhost' IDENTIFIED BY '$PASS_DBADMIN';"
mysql -e "GRANT ALL PRIVILEGES ON *.* TO 'dbadmin'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"

# 5. Un toque de realismo: un "leeme" en el share
cat <<EOF > /srv/smb/publico/leeme.txt
AVISO PARA SISTEMAS:
Se ha dejado el backup de la clave de dbadmin temporalmente aquí para la migración.
Por favor, borrar tras finalizar el despliegue de la base de datos.
EOF

# Cambiamos la contraseña de vagrant a algo aleatorio e impronunciable
NUEVA_PASS_VAGRANT=$(cat /proc/sys/kernel/random/uuid)
echo "vagrant:$NUEVA_PASS_VAGRANT" | chpasswd

# Modificamos el config de SSH
sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Reiniciamos el servicio
systemctl restart ssh


echo "Data-server configurado"