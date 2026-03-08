# Práctica de pivoting
Para desplegar:
``` 
vagrant up
```
Poner un máquina virtual (Un Kali, por ejemplo) con un adaptador de red interna, en la red 'red_wan', con una IP de 203.0.113.0/24 (Ej. 203.0.113.100).

## Objetivo
Tomar el control de una máquina de la red interna con un servidor web expuesto, y de aquí, enumerar la red interna, encontrar las máquinas disponibles y exfiltrar la base de datos de la organización de la máquina correspondiente.

Para borrar:
```
vagrant destroy
```