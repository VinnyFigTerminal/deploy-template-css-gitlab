FROM nginx:stable-alpine

RUN rm -rf /usr/share/nginx/html
COPY site/ /usr/share/nginx/html/
RUN nginx -t

HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
