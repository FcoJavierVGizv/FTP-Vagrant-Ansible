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

![Inventario](img/comprobacion.png)

## Provisionamiento del servidor DNS

El servidor DNS se instala en `dns.franciscoj.test` (192.168.57.5) con BIND9 mediante el playbook `dns/dns.yml`.

### Ficheros de configuración (`dns/files/`)

- `named.conf.options`: opciones generales. La recursión solo se permite al propio servidor y a la red 192.168.57.0/24.
- `named.conf.local`: declara la zona directa `franciscoj.test` y la zona inversa `57.168.192.in-addr.arpa`.
- `db.franciscoj.test`: zona directa con los registros A de `dns` y `negocio`, y los CNAME `www` y `ftp` apuntando a `negocio`.
- `db.192.168.57`: zona inversa con los registros PTR de `dns` y `negocio`.

### Playbook

`dns/dns.yml` instala `bind9`, copia las configuraciones a `/etc/bind/` y las zonas a `/var/lib/bind/`, valida la sintaxis con `named-checkconf` y `named-checkzone`, y reinicia el servicio solo si algún fichero ha cambiado.

Comprobación de sintaxis y ejecución:

![Comprobación de sintaxis del playbook](img/playbook.png)
![Resultado de la ejecución](img/recap.png)

Al ejecutarlo una segunda vez no hay cambios (`changed=0`), lo que demuestra que es idempotente:

![Segunda ejecución sin cambios](img/recap2.png)

### Pruebas

El script `dns/pruebas-dns.sh` consulta con `dig` los registros directos, los CNAME y los inversos, y comprueba que devuelven los valores esperados:

![Pruebas DNS](img/pruebas-dns.png)

![Tablero tras completar la configuración de Ansible y el servidor DNS](img/tablero-dns.png)

## Provisionamiento del servidor web

El servidor web se instala en `negocio.franciscoj.test` (192.168.57.7) con Apache2 mediante el playbook `web/web.yml`.

### Playbook

`web/web.yml` instala `apache2`, publica la página `web/files/index.html` en `/var/www/html/`, deja el servicio habilitado y activo, y lo reinicia solo si el contenido ha cambiado.

Comprobación de sintaxis y ejecución:

![Comprobación de sintaxis del playbook web](img/web-playbook.png)
![Resultado de la ejecución](img/web-recap.png)

Al ejecutarlo una segunda vez no hay cambios (`changed=0`), lo que demuestra que es idempotente:

![Segunda ejecución sin cambios](img/web-recap2.png)

### Prueba

El script `web/pruebas-web.sh` usa `curl` para comprobar que el servidor responde con código 200 y devuelve la página de prueba:

![Prueba del servidor web](img/web-prueba.png)