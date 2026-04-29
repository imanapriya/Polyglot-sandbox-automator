#!/bin/bash

# Utility colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

COMMAND=$1

check_tools() {
    echo "Checking tools..."
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}Docker could not be found. Please install Docker.${NC}"
        exit 1
    fi
    if ! command -v git &> /dev/null; then
        echo -e "${RED}Git could not be found. Please install Git.${NC}"
        exit 1
    fi
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        echo -e "${RED}Docker Compose could not be found.${NC}"
        exit 1
    fi
    echo -e "${GREEN}Tools OK!${NC}"
}

setup() {
    check_tools
    echo "Setting up environment..."
    mkdir -p temp
    
    echo "Pulling base images..."
    docker pull python:3.9-slim
    docker pull node:18-slim
    docker pull node:18-alpine
    docker pull redis:alpine
    echo -e "${GREEN}Setup complete.${NC}"
}

build() {
    echo "Building images..."
    COMMIT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo "latest")
    
    echo "Building Python runner..."
    docker build -t sandbox-python:$COMMIT_HASH -t sandbox-python:latest -f containers/python/Dockerfile .
    
    echo "Building Node.js runner..."
    docker build -t sandbox-nodejs:$COMMIT_HASH -t sandbox-nodejs:latest -f containers/nodejs/Dockerfile .
    
    echo "Building API via docker compose..."
    if docker compose version &> /dev/null; then
        docker compose build
    else
        docker-compose build
    fi
    
    echo -e "${GREEN}Build complete.${NC}"
}

test_api() {
    echo "Starting services for tests..."
    if docker compose version &> /dev/null; then
        docker compose up -d
    else
        docker-compose up -d
    fi
    
    echo "Waiting for API to be ready..."
    sleep 5
    
    echo "Testing Python Execution..."
    curl -s -X POST http://localhost:3000/execute \
        -H "Content-Type: application/json" \
        -d '{"language": "python", "code": "print(\"Hello World from Python!\")"}' | grep -q "Hello World from Python!"
    if [ $? -eq 0 ]; then
        echo -e "Python Test: ${GREEN}PASS${NC}"
    else
        echo -e "Python Test: ${RED}FAIL${NC}"
    fi

    echo "Testing Node.js Execution..."
    curl -s -X POST http://localhost:3000/execute \
        -H "Content-Type: application/json" \
        -d '{"language": "nodejs", "code": "console.log(\"Hello World from Node.js!\");"}' | grep -q "Hello World from Node.js!"
    if [ $? -eq 0 ]; then
        echo -e "Node.js Test: ${GREEN}PASS${NC}"
    else
        echo -e "Node.js Test: ${RED}FAIL${NC}"
    fi

    if docker compose version &> /dev/null; then
        docker compose stop
    else
        docker-compose stop
    fi
}

clean() {
    echo "Cleaning up..."
    if docker compose version &> /dev/null; then
        docker compose down -v
    else
        docker-compose down -v
    fi
    rm -rf temp/*
    rm -rf dist/
    rm -rf node_modules/
    echo -e "${GREEN}Clean up complete.${NC}"
}

logs() {
    echo "Tailing logs (highlighting ERROR and CRITICAL in red)..."
    if docker compose version &> /dev/null; then
        docker compose logs -f | awk -v red="$RED" -v nc="$NC" '
            /ERROR|CRITICAL/ { print red $0 nc; next }
            { print }
        '
    else
        docker-compose logs -f | awk -v red="$RED" -v nc="$NC" '
            /ERROR|CRITICAL/ { print red $0 nc; next }
            { print }
        '
    fi
}

case $COMMAND in
    setup)
        setup
        ;;
    build)
        build
        ;;
    test)
        test_api
        ;;
    clean)
        clean
        ;;
    logs)
        logs
        ;;
    *)
        echo "Usage: ./scripts/manage.sh {setup|build|test|clean|logs}"
        exit 1
        ;;
esac
