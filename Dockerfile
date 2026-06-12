# 에코 씨앗 성향 테스트 — static single-page app served by nginx.
# No runtime, no app server: just the HTML + its two referenced image assets.
FROM nginx:1.27-alpine

# Replace the default nginx site config + content with ours.
RUN rm -rf /usr/share/nginx/html/*
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/
COPY tomato-mark.jpg character-photo.jpg /usr/share/nginx/html/
COPY assets/ /usr/share/nginx/html/assets/

EXPOSE 80

# wget ships with the alpine image; treat a non-200 root as unhealthy.
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://localhost/ >/dev/null 2>&1 || exit 1

CMD ["nginx", "-g", "daemon off;"]
