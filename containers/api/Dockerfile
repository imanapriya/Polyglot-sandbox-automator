FROM node:18-alpine

# Install docker CLI to be able to run docker commands from the API container
RUN apk add --no-cache docker-cli

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY tsconfig.json ./
COPY src ./src

RUN npm run build

CMD ["npm", "start"]
