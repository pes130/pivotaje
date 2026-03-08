#!/bin/sh

echo "########################################"
echo "# Aprovisionando WWW"
echo "########################################"

# 1. Limpieza y actualización
apk update
apk del apache2 apache2-ssl apache2-utils php81-apache2 2>/dev/null
killall httpd 2>/dev/null

# 2. Instalación de Nginx, OpenSSL y PHP 8.1
# Instalamos php81-fpm (el motor) y php81 (el lenguaje)
apk add nginx openssl php81 php81-fpm php81-opcache php81-gd php81-mysqli php81-curl php81-json nmap curl

# 3. Certificados SSL (Igual que antes)
mkdir -p /etc/ssl/private /etc/ssl/certs
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/nginx-selfsigned.key \
  -out /etc/ssl/certs/nginx-selfsigned.crt \
  -subj "/C=ES/ST=Almeria/L=Almeria/O=IES_CELIA_VINAS/OU=IT/CN=localhost"

# 4. Configuración de Nginx para soportar PHP
rm -f /etc/nginx/http.d/default.conf

cat <<EOF > /etc/nginx/http.d/servidor_web.conf
server {
    listen 80;
    listen [::]:80;
    listen 443 ssl;
    listen [::]:443 ssl;

    server_name localhost;

    ssl_certificate /etc/ssl/certs/nginx-selfsigned.crt;
    ssl_certificate_key /etc/ssl/private/nginx-selfsigned.key;

    root /var/www/localhost/htdocs;
    index index.php index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }

    # Configuración para procesar archivos PHP
    location ~ \.php$ {
        fastcgi_pass 127.0.0.1:9000;
        fastcgi_index index.php;
        include fastcgi.conf;
    }
}
EOF

# 5. Configurar PHP-FPM para que escuche correctamente
# Por defecto en Alpine suele venir configurado, pero aseguramos permisos
sed -i 's/user = nobody/user = nginx/g' /etc/php81/php-fpm.d/www.conf
sed -i 's/group = nobody/group = nginx/g' /etc/php81/php-fpm.d/www.conf

# 6. Preparar el directorio web con el Whois vulnerable (Bootstrap UI)
mkdir -p /var/www/localhost/htdocs

cat > /var/www/localhost/htdocs/index.php << 'EOF'
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Network Tools - DMZ Internal</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        body { background-color: #f8f9fa; }
        .container { margin-top: 50px; max-width: 800px; }
        .result-box { background-color: #212529; color: #0dfd05; padding: 15px; border-radius: 5px; font-family: monospace; white-space: pre-wrap; margin-top: 20px; min-height: 100px;}
    </style>
</head>
<body>
    <div class="container">
        <div class="card shadow-sm">
            <div class="card-header bg-primary text-white">
                <h3 class="card-title mb-0">Herramienta de Diagnóstico Whois</h3>
            </div>
            <div class="card-body">
                <p class="text-muted">Introduce una IP o dominio para realizar una consulta WHOIS desde nuestra red.</p>
                <form method="POST" class="row g-3">
                    <div class="col-auto" style="flex-grow: 1;">
                        <input type="text" name="target" class="form-control" placeholder="ej. google.com o 8.8.8.8" required>
                    </div>
                    <div class="col-auto">
                        <button type="submit" class="btn btn-primary">Consultar</button>
                    </div>
                </form>

                <?php
                if (isset($_POST['target'])) {
                    $target = $_POST['target'];
                    echo '<div class="result-box">';
                    echo "<strong>Resultado para: " . htmlspecialchars($target) . "</strong>\n\n";
                    
                    // VULNERABILIDAD: Inyección de comandos clásica
                    // El alumno puede usar: ; id  o  | nc -e /bin/sh ...
                    $result = shell_exec("whois " . $target);
                    
                    if (empty($result)) {
                        echo "No se obtuvieron resultados o el comando falló.";
                    } else {
                        echo htmlspecialchars($result);
                    }
                    echo '</div>';
                }
                ?>
            </div>
            <div class="card-footer text-center text-muted">
                &copy; IES Celia Viñas
            </div>
        </div>
    </div>
</body>
</html>
EOF

# Importante: Para que el comando whois funcione en Alpine, hay que instalarlo
apk add whois

chown -R nginx:nginx /var/www/localhost/htdocs

# 7. Iniciar los servicios
rc-update add nginx default
rc-update add php-fpm81 default
rc-service php-fpm81 restart
rc-service nginx restart

# Cambiamos la contraseña de vagrant a algo aleatorio e impronunciable
NUEVA_PASS_VAGRANT=$(cat /proc/sys/kernel/random/uuid)
echo "vagrant:$NUEVA_PASS_VAGRANT" | chpasswd

# Modificamos el config de SSH
sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Reiniciamos el servicio
rc-service sshd restart 2>/dev/null || true

echo "------ FIN ------"