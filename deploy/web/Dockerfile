FROM nginx:1.25-alpine

RUN apk add --no-cache openssl

COPY nginx/opshub.conf /etc/nginx/templates/default.conf.template
COPY web/40-ensure-tls.sh /docker-entrypoint.d/40-ensure-tls.sh
COPY artifacts/web/ /usr/share/nginx/html/

RUN chmod 755 /docker-entrypoint.d/40-ensure-tls.sh

EXPOSE 80 443
