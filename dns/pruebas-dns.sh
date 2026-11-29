#!/usr/bin/env bash
# Comprueba los registros directos e inversos del servidor DNS
DNS=192.168.57.5
DOM=franciscoj.test
fallos=0

comprobar() {
  # $1 = descripción, $2 = valor esperado, $3 = valor obtenido
  if [ "$3" = "$2" ]; then
    echo "OK     $1 -> $3"
  else
    echo "FALLO  $1: esperado '$2', obtenido '$3'"
    fallos=$((fallos + 1))
  fi
}

comprobar "dns.$DOM (A)"     "192.168.57.5"          "$(dig @$DNS +short dns.$DOM A)"
comprobar "negocio.$DOM (A)" "192.168.57.7"          "$(dig @$DNS +short negocio.$DOM A)"
comprobar "www.$DOM (CNAME)" "negocio.$DOM."         "$(dig @$DNS +short www.$DOM CNAME)"
comprobar "ftp.$DOM (CNAME)" "negocio.$DOM."         "$(dig @$DNS +short ftp.$DOM CNAME)"
comprobar "192.168.57.5 (PTR)" "dns.$DOM."           "$(dig @$DNS +short -x 192.168.57.5)"
comprobar "192.168.57.7 (PTR)" "negocio.$DOM."       "$(dig @$DNS +short -x 192.168.57.7)"

if [ "$fallos" -eq 0 ]; then
  echo "Todas las pruebas DNS han terminado correctamente"
fi
exit "$fallos"