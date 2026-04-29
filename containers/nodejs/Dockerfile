FROM node:18-slim

# Create a non-root user
RUN useradd -m sandboxuser
USER sandboxuser

WORKDIR /app/code

ENTRYPOINT ["node"]
