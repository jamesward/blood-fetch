# OpenSSL servers speaking TLS 1.2, one variant per port, with a test CA (serve.sh).
FROM alpine:3.20
RUN apk add --no-cache openssl
COPY serve.sh /serve.sh
RUN sh /serve.sh setup
CMD ["sh", "/serve.sh", "run"]
