FROM alpine:3.25

LABEL maintainer="Heorhii Verenych <heorhii.verenych@nure.ua>"

ENV SERVER_NAME=localhost

# Один шар: пакет, каталог PID-файлу та налаштування сервера; кеш apk не зберігається
RUN apk add --no-cache apache2 && \
    mkdir -p /run/apache2 && \
    printf 'ServerName ${SERVER_NAME}\nServerTokens Prod\nErrorDocument 404 /404.html\n' > /etc/apache2/conf.d/site.conf

COPY public_html/ /var/www/localhost/htdocs/

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1

CMD ["httpd", "-D", "FOREGROUND"]
