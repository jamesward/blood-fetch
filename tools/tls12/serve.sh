#!/bin/sh
# `setup` makes a CA, server certificates under it and the files served; `run` starts one
# `openssl s_server` per variant (ports below), then prints "ready".
set -e
D=/srv
if [ "$1" = setup ]; then
  mkdir -p $D/www && cd $D
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 3650 -subj /CN=blood-fetch-test-ca \
    -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign,cRLSign -keyout ca.key -out ca.pem
  leaf() { # name keyopts san
    openssl req -new -newkey $2 -nodes -subj /CN=$1 -keyout $1.key -out $1.csr
    printf "basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName=%s\n" "$3" > $1.ext
    openssl x509 -req -in $1.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 3650 -extfile $1.ext -out $1.pem
  }
  leaf rsa "rsa:2048" "IP:127.0.0.1,DNS:localhost"
  leaf ec "ec -pkeyopt ec_paramgen_curve:P-256" "IP:127.0.0.1,DNS:localhost"
  leaf ed "ed25519" "IP:127.0.0.1,DNS:localhost"
  leaf other "rsa:2048" "DNS:other.example"
  body="hello over TLS 1.2"
  printf "HTTP/1.0 200 OK\r\nContent-Type: text/plain\r\nContent-Length: %s\r\n\r\n%s" ${#body} "$body" > www/ok
  printf "HTTP/1.0 302 Found\r\nLocation: /ok\r\nContent-Length: 0\r\n\r\n" > www/redirect
  printf "HTTP/1.0 404 Not Found\r\nContent-Length: 7\r\n\r\nmissing" > www/missing
  big=$(head -c 3000 /dev/zero | tr '\0' 'x')
  printf "HTTP/1.0 200 OK\r\nContent-Length: 3000\r\n\r\n%s" "$big" > www/big
  # No Content-Length: the body ends with the connection, so it needs close_notify.
  printf "HTTP/1.0 200 OK\r\nContent-Type: text/plain\r\n\r\nuntil close" > www/close
  exit 0
fi
cd $D/www
s() { # port cert extra...
  p=$1; c=$2; shift 2
  openssl s_server -quiet -HTTP -accept $p -cert ../$c.pem -key ../$c.key -cert_chain ../ca.pem "$@" &
}
s 4431 rsa -tls1_2
s 4432 rsa -tls1_2 -cipher ECDHE-RSA-AES128-GCM-SHA256 -groups P-256
s 4433 rsa -tls1_2 -cipher ECDHE-RSA-AES256-GCM-SHA384 -groups P-384
s 4434 rsa -tls1_2 -cipher ECDHE-RSA-CHACHA20-POLY1305 -groups X25519
s 4435 ec -tls1_2 -cipher ECDHE-ECDSA-AES128-GCM-SHA256 -groups X25519
s 4436 ec -tls1_2 -cipher ECDHE-ECDSA-AES256-GCM-SHA384 -groups P-384 -sigalgs ECDSA+SHA384
s 4437 ec -tls1_2 -cipher ECDHE-ECDSA-CHACHA20-POLY1305 -groups P-256
s 4438 rsa -tls1_2 -cipher ECDHE-RSA-AES128-GCM-SHA256 -sigalgs RSA+SHA256
s 4439 rsa -tls1_2 -no_ems
# TLS 1.3 too: its TLS 1.2 ServerHello carries the downgrade mark.
s 4440 rsa
s 4441 rsa -tls1_2 -verify 1
s 4442 rsa -tls1_2 -cipher DHE-RSA-AES128-GCM-SHA256
s 4443 other -tls1_2
s 4444 ed -tls1_2 -cipher ECDHE-ECDSA-AES128-GCM-SHA256
s 4445 rsa -tls1_2 -cipher ECDHE-RSA-AES256-GCM-SHA384 -sigalgs RSA+SHA512
# TLS 1.3 alone: a host that has dropped TLS 1.2.
s 4446 rsa -tls1_3
sleep 1
echo ready
wait
