FROM python:3.9-slim

# Create a non-root user
RUN useradd -m sandboxuser
USER sandboxuser

WORKDIR /app/code

ENTRYPOINT ["python3"]
