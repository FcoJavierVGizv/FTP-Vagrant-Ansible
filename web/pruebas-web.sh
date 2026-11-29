#!/usr/bin/env bash
# Comprueba que Apache responde y sirve la página de prueba
URL=http://192.168.57.7

codigo=$(curl -s -o /dev/null -w "%{http_code}" "$URL")
contenido=$(curl -s "$URL")

if [ "$codigo" = "200" ] && echo "$contenido" | grep -q "Servidor web de franciscoj.test"; then
  echo "OK     $URL responde 200 y muestra la página de prueba"
  exit 0
else
  echo "FALLO  código HTTP: $codigo"
  exit 1
fi