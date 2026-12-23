# nginx speaking TLS 1.2 alone, with a certificate for 127.0.0.1 made at build time.
FROM nginx:1.27-alpine
RUN apk add --no-cache openssl \
 && openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj /CN=127.0.0.1 \
      -addext subjectAltName=IP:127.0.0.1 -keyout /etc/nginx/key.pem -out /etc/nginx/cert.pem
COPY default.conf /etc/nginx/conf.d/default.conf
