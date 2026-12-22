# Dockerfile - packages the static portfolio website into an nginx image.
# Build: docker build -t portfolio-site:1.0 .
# Run:   docker run -d --name portfolio --restart unless-stopped -p 80:80 portfolio-site:1.0
FROM nginx:alpine
COPY site/ /usr/share/nginx/html/
RUN chmod -R a+rX /usr/share/nginx/html
EXPOSE 80
