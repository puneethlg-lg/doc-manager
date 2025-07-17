# CIP Document Manager App

The CIP Document Manager App is a Ruby on Rails application designed to manage and organize documents efficiently. This project provides a robust development environment setup using Docker, Docker Compose, and Visual Studio Code Dev Containers.

## Features

- **Web Application**: Accessible via a browser at [localhost:3005](http://localhost:3005/).
- **Database**: PostgreSQL database running in a Docker container.
- **Development Environment**: Multiple options for setting up the development environment:
  - Docker Compose
  - Local setup with database in Docker
  - Visual Studio Code Dev Containers
- **Testing**: System tests can be run using Rails' built-in testing framework.

## Development Setup

### Option 1: Dev Setup with Docker Compose

This setup runs the application and database in Docker containers.

```bash
# Build all containers
$ docker compose build

# Start containers in detached mode
$ docker compose up -d

# Get a shell within the app container
$ docker compose exec app /bin/bash

# Start the Rails server
$ bin/rails s -b 0.0.0.0 -p 3005

# Run tests
$ bin/rails test

# Run system tests
$ bin/rails test:system

# Run rubocop with autocorrection
$ bin/rubocop -A

# Stop and remove containers
$ docker compose down
```

### Option 2: Dev Setup Running Locally with Database in Docker

This setup is ideal for Linux, WSL, or macOS users who prefer running the application locally while using Docker for the database.

```bash
# Build the database container
$ docker compose build db

# Start the database container
$ docker compose up -d db

# Install gems
$ bundle install

# Start the Rails server
$ rails server -p 3005

# Start Rails console
$ rails console

# Run tests
$ rails test

# Run system tests
$ rails test:system
# Run rubocop with autocorrection
$ rubocop -A

# Stop the database container
$ docker compose down db
```

### Option 3: Dev Setup with Devcontainer (VS Code)

For Visual Studio Code users, the development environment can be set up using Dev Containers. This allows you to develop the application in a Docker container connected to your local workspace.

1. Install the Dev Containers plugin in VS Code.
2. Open the project in VS Code, and it will prompt you to connect to the Dev Container.
3. Once connected, you can start developing.

```bash
# Start the Rails server
$ bin/rails s -b 0.0.0.0 -p 3005

# Run tests
$ bin/rails test

# Run system tests
$ bin/rails test:system

# Run rubocop with autocorrection
$ bin/rubocop -A
```

## Project Structure

- **`app/`**: Contains the main application code (models, views, controllers).
- **`config/`**: Configuration files for the application.
- **`db/`**: Database migrations and schema.
- **`test/`**: Test files for the application.
- **`docker-compose.yml`**: Docker Compose configuration for the development environment.
- **`Dockerfile`**: Docker image definition for the application.
- **`.devcontainer/`**: Configuration for Visual Studio Code Dev Containers.

## Prerequisites

- Docker and Docker Compose installed on your machine.
- Ruby (recommended with rbenv) and Rails installed for local setup.
- Visual Studio Code with the Dev Containers plugin for Devcontainer setup.
