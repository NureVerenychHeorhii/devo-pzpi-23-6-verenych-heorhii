FROM php:8.4-cli-alpine
COPY index.php /app/index.php
USER www-data
EXPOSE 8000
CMD ["php", "-S", "0.0.0.0:8000", "/app/index.php"]
