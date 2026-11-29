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
- FileZilla (cliente) o WinSCP, para probar el FTP desde el anfitrión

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
   Tarda unos 10-15 minutos. Al crear la máquina `ansible`, el script `script/ansible.sh` instala Ansible, copia los ficheros del proyecto y lanza automáticamente los tres playbooks (DNS, web y FTP), sin ninguna intervención manual.
3. Entrar en el nodo de control:
   ```bash
   vagrant ssh ansible
   ```
4. Ejecutar las pruebas desde el nodo de control:
   ```bash
   bash dns/pruebas-dns.sh
   bash web/pruebas-web.sh
   ```
5. Si se modifica algún fichero y hay que volver a aplicarlo, desde el anfitrión:
   ```bash
   vagrant provision ansible
   ```
   También se puede lanzar un playbook a mano desde el nodo de control, por ejemplo `ansible-playbook ftp/ftp.yml --vault-password-file ~/.vault_pass.txt`.

### Usar los nombres desde el anfitrión

Para escribir `www.franciscoj.test` en el navegador o `ftp.franciscoj.test` en FileZilla, el equipo anfitrión debe usar el servidor DNS `192.168.57.5`. En Windows, desde un PowerShell como administrador, basta con una regla DNS para este dominio:

```powershell
Add-DnsClientNrptRule -Namespace ".franciscoj.test" -NameServers "192.168.57.5"
```

### Servicios y cuentas de prueba

| Servicio | Dirección | Detalles |
|---|---|---|
| Web | http://www.franciscoj.test | Apache2 |
| FTP | ftp.franciscoj.test, puerto 21 | FTP explícito sobre TLS, certificado autofirmado |

| Usuario | Contraseña | Comportamiento |
|---|---|---|
| `ana` | `ana` | Entra en `/var/www/html` y puede publicar páginas. No está enjaulada |
| `juan` | `juan` | Enjaulado en su directorio personal |

Las contraseñas se guardan como hash en `ftp/vars/vault.yml`, cifrado con Ansible Vault. La contraseña del vault está en `vault_pass.txt`, solo para esta práctica y no se haría así en un entorno real.

## Gestión del proyecto

![Tablero inicial de GitHub Projects](img/tablero-inicial.png)

![Tablero tras completar Licencia, README y Vagrant](img/tablero-vagrant.png)

![Tablero tras completar la configuración de Ansible y el servidor DNS](img/tablero-dns.png)

![Tablero final](img/tablero-ftp.png)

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

## Acceso a los servidores desde el anfitrión

Para usar los nombres de la práctica desde el PC, se configura el DNS `192.168.57.5` como servidor DNS del adaptador de red y se crea una regla DNS en Windows para el dominio `.franciscoj.test`.

![Resolución de ftp.franciscoj.test](img/dns-nslookup.png)
![Web servida por Apache](img/web-navegador.png)

## Provisionamiento del servidor FTP

El servidor FTP se instala en `negocio.franciscoj.test` (192.168.57.7) con `vsftpd`, mediante el playbook `ftp/ftp.yml`.

### Qué hace el playbook

- Instala `vsftpd` y las dependencias para generar el certificado.
- Crea los grupos `ftpusers` y `webpublish` y los usuarios `juan` y `ana`. Las contraseñas se guardan como hash en `ftp/vars/vault.yml`, cifrado con Ansible Vault.
- Deja `/var/www/html` con el grupo `webpublish` y el bit setgid, para que `ana` pueda publicar páginas.
- Genera una clave privada y un certificado autofirmado para `ftp.franciscoj.test` con la colección `community.crypto`.
- Copia `vsftpd.conf`, la lista de usuarios sin jaula y la configuración propia de `ana`.

![Comprobación de sintaxis](img/ftp-playbook.png)
![Ejecución del playbook](img/ftp-recap.png)
![Segunda ejecución](img/ftp-recap2.png)

### Configuración de vsftpd

| Opción | Efecto |
|---|---|
| `listen=YES`, `listen_ipv6=NO` | Modo independiente (sin inetd) y escucha solo en IPv4 |
| `anonymous_enable=NO` | Rechaza el acceso anónimo |
| `local_enable=YES` | Solo cuentas locales autenticadas |
| `chroot_local_user=YES` + `chroot_list_enable=YES` | Enjaula a todos en su home excepto a los usuarios de `/etc/vsftpd.chroot_list` (`ana`) |
| `allow_writeable_chroot=YES` | vsftpd se niega a enjaular a un usuario cuyo directorio es escribible; esta opción lo permite. Sin ella `juan` no podría conectarse |
| `user_config_dir` + `local_root=/var/www/html` | La raíz FTP de `ana` es el directorio web |
| `ssl_enable=YES`, `force_local_logins_ssl=YES`, `force_local_data_ssl=YES` | Obliga a usar FTP explícito sobre TLS |
| `ssl_tlsv1=NO`, `ssl_sslv2=NO`, `ssl_sslv3=NO` | Desactiva protocolos obsoletos |
| `rsa_cert_file`, `rsa_private_key_file` | Certificado y clave autofirmados |
| `pasv_min_port`/`pasv_max_port`/`pasv_address` | Rango de puertos pasivos |

El servicio está activo y escucha solo en `0.0.0.0:21`:

![Servicio vsftpd escuchando](img/ftp-escucha.png)

### Pruebas con FileZilla

Todas las conexiones se hacen con el nombre `ftp.franciscoj.test` y FTP explícito sobre TLS.

**Certificado autofirmado.** FileZilla avisa de que no es de confianza y muestra el nombre `ftp.franciscoj.test`:

![Aviso del certificado](img/ftp-certificado.png)

**Usuario `ana`.** Entra directamente en `/var/www/html`:

![ana conectada](img/ftp-ana-conectado.png)

Sube un `index.html` modificado y Apache sirve la página nueva:

![Subida de la página](img/ftp-ana-subida.png)
![Página modificada](img/web-modificada.png)

No está enjaulada: puede listar directorios fuera de su carpeta, como `/etc`:

![ana fuera de su directorio](img/ftp-ana-fuera.png)

**Usuario `juan`.** Queda enjaulado en `/`:

![juan conectado](img/ftp-juan.png)

Al intentar entrar en `/var/www/html` el servidor responde `550 Failed to change directory`:

![juan no puede salir](img/ftp-juan-jaula.png)

**Accesos rechazados.** El acceso anónimo y un usuario con contraseña incorrecta no pueden entrar:

![Acceso anónimo rechazado](img/ftp-anonimo.png)
![Contraseña incorrecta rechazada](img/ftp-incorrecto.png)

## Comprobación final

Para comprobar que el proyecto es reproducible, se borraron las máquinas (`vagrant destroy -f`), se clonó el repositorio en una carpeta nueva y se ejecutó `vagrant up`. El script `script/ansible.sh` instala Ansible en el nodo de control, copia los ficheros y lanza los tres playbooks (DNS, web y FTP) sin ninguna intervención manual. Los tres terminan con `failed=0`:

![Resultado de vagrant up desde un clon limpio](img/vagrant-up-final.png)

Después se comprobaron los registros DNS, la web y el estado de `vsftpd`:

![Comprobaciones tras el despliegue](img/prueba-final-comprobaciones.png)