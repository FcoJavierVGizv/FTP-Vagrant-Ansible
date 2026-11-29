# FTP con Vagrant y Ansible

**Autor:** FºJavier Vicaria Garcia
**Repositorio:** https://github.com/FcoJavierVGizv/FTP-Vagrant-Ansible

## Objetivo

Desplegar de forma automatizada una infraestructura de tres máquinas virtuales
con Vagrant y configurarla con Ansible desde un nodo controlador:

- `dns.franciscoj.test`: servidor DNS (BIND9).
- `negocio.franciscoj.test`: servidor web (Apache) y servidor FTP seguro con TLS (vsftpd).
- `ansible.franciscoj.test`: nodo controlador desde el que se ejecuta Ansible.

## Herramientas utilizadas

- **GitHub** y **GitHub Projects**: repositorio y gestión de tareas.
- **Vagrant** y **VirtualBox**: creación de las máquinas virtuales (Debian Bookworm).
- **Ansible** y **Ansible Vault**: provisionamiento y cifrado de contraseñas.
- **BIND9**: servidor DNS.
- **Apache2**: servidor web.
- **vsftpd**: servidor FTP con TLS.
- **FileZilla** o **WinSCP**: cliente FTP para las pruebas.

## Puesta en marcha

### Requisitos

- VirtualBox
- Vagrant
- Git

### Pasos básicos

1. Clonar el repositorio:
   ```bash
   git clone https://github.com/FcoJavierVGizv/FTP-Vagrant-Ansible.git
   cd FTP-Vagrant-Ansible
   ```
2. Levantar las máquinas virtuales:
   ```bash
   vagrant up
   ```
3. Entrar en el nodo de control:
   ```bash
   vagrant ssh ansible
   ```

## Gestión del proyecto

![Tablero inicial de GitHub Projects](img/tablero-inicial.png)

![Tablero tras completar Licencia, README y Vagrant](img/tablero-vagrant.png)

## Infraestructura con Vagrant

Se definen tres máquinas virtuales basadas en `debian/bookworm64` en la red privada 192.168.57.0/24:

| Máquina | Nombre | IP | Función |
|---|---|---|---|
| dns | dns.franciscoj.test | 192.168.57.5 | Servidor DNS |
| ansible | ansible.franciscoj.test | 192.168.57.6 | Nodo de control de Ansible |
| negocio | negocio.franciscoj.test | 192.168.57.7 | Servidor web y FTP seguro |

![Estado de las máquinas con vagrant status](img/vagrant-status.png)

## Configuración de Ansible

El nodo `ansible` ejecuta Ansible contra `dns` y `negocio`. Su configuración está en `ansible.cfg` y el inventario en `inventory.yml`, y ambos se copian a la máquina desde `script/ansible.sh`.

### ansible.cfg

- `inventory = inventory.yml`: inventario por defecto, así no hace falta usar `-i`.
- `remote_user = vagrant`: usuario SSH común a todas las máquinas.
- `host_key_checking = False`: desactiva la comprobación de la huella SSH del servidor para simplificar las primeras conexiones. No afecta a los certificados TLS. Reduce la seguridad y no debe usarse en producción.
- `interpreter_python = auto_silent`: detecta el intérprete de Python sin mostrar avisos.

La clave privada que usa Ansible es la clave insegura conocida de Vagrant, por lo que solo es válida para esta práctica.

### inventory.yml

Define en formato YAML los alias `dns` (192.168.57.5) y `negocio` (192.168.57.7) y la clave SSH de cada uno.

### Comprobaciones

![Inventario](img/ansible-inventario.png)
![Ping](img/ansible-ping.png)
![Uptime](img/ansible-uptime.png)