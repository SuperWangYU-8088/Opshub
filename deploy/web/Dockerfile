FROM nginx:1.25-alpine

COPY nginx/opshub.conf /etc/nginx/conf.d/default.conf
COPY artifacts/web/ /usr/share/nginx/html/

EXPOSE 80
