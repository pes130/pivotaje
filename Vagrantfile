N = "99" # Tu número de clase
iniciales = "TUS-INICIALES"

Vagrant.configure("2") do |config|

# Definición del equipo gw
  config.vm.define "gw" do |gw|
    gw.vm.box = "bento/ubuntu-24.04"
    gw.vm.hostname = "gw-#{iniciales}"
    # eth1: WAN (Mismo 'intnet' que el externo)
    gw.vm.network "private_network", ip: "203.0.113.254", netmask: "255.255.255.0", virtualbox__intnet: "red_wan"
    # eth2: DMZ
    gw.vm.network "private_network", ip: "172.1.#{N}.1", netmask: "255.255.255.0", virtualbox__intnet: "red_dmz" 
    gw.vm.provision "shell", path: "gw/provision.sh"   
    # hacemos que se ejecute el script del cortafuegos siempre que reiniciemos
    gw.vm.provision "shell", 
        run: "always",
        path: "gw/firewall/firewall.sh",
        env: { 
          "N" => N 
        }
    gw.vm.provider "virtualbox" do |vb|
        vb.name = "gw"
        vb.gui = false
        vb.memory = "768"
        vb.cpus = 1
        vb.linked_clone = true
        vb.customize ["modifyvm", :id, "--groups", "/he-pivot"]
    end
  end        
  
  
  # WWW en DMZ
  config.vm.define "www" do |www|
    www.vm.box = "generic/alpine319"
    www.vm.hostname = "www-#{iniciales}"
    www.vm.network "private_network", ip: "172.1.#{N}.3", netmask: "255.255.255.0", virtualbox__intnet: "red_dmz" 
    www.vm.provision "shell", path: "www/provision.sh"
    # eliminar default gw en eth0 – red NAT creada por defecto
    www.vm.provision "shell",
        run: "always",
        inline:  "ip route del default && ip route add default via 172.1.#{N}.1"     
    www.vm.provider "virtualbox" do |vb|
        vb.name = "www-dmz"
        vb.gui = false
        vb.memory = "512"
        vb.cpus = 1
        vb.linked_clone = true
        vb.customize ["modifyvm", :id, "--groups", "/he-pivot"]
    end
  end

  # data-server en DMZ
  config.vm.define "dataserver" do |dataserver|
    dataserver.vm.box = "bento/ubuntu-24.04"
    dataserver.vm.hostname = "dataserver-#{iniciales}"
    dataserver.vm.network "private_network", ip: "172.1.#{N}.5", netmask: "255.255.255.0", virtualbox__intnet: "red_dmz" 
    dataserver.vm.provision "shell", path: "dataserver/provision.sh"
    # eliminar default gw en eth0 – red NAT creada por defecto
    dataserver.vm.provision "shell",
        run: "always",
        inline:  "ip route del default && ip route add default via 172.1.#{N}.1"     
    dataserver.vm.provider "virtualbox" do |vb|
        vb.name = "dataserver-dmz"
        vb.gui = false
        vb.memory = "768"
        vb.cpus = 1
        vb.linked_clone = true
        vb.customize ["modifyvm", :id, "--groups", "/he-pivot"]
    end
  end
end

