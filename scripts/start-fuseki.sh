#!/bin/bash

# Fuseki startup script
# Make sure to have Apache Jena Fuseki downloaded and configured

FUSEKI_HOME=${FUSEKI_HOME:-"/opt/homebrew/opt/fuseki"}
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/fuseki-config.ttl"
DATABASE_DIR="$PROJECT_DIR/databases"

# Create databases directory if it doesn't exist
mkdir -p "$DATABASE_DIR"

# Check if Fuseki is available
if [ ! -d "$FUSEKI_HOME" ]; then
    echo "Error: FUSEKI_HOME is not set or directory doesn't exist: $FUSEKI_HOME"
    echo "Please set FUSEKI_HOME environment variable to point to your Fuseki installation"
    echo "or install Fuseki and update this script"
    echo ""
    echo "To install Fuseki:"
    echo "1. Download from: https://jena.apache.org/download/"
    echo "2. Extract to a directory like /opt/apache-jena-fuseki"
    echo "3. Set FUSEKI_HOME environment variable"
    exit 1
fi

echo "Starting Fuseki server..."
echo "Project directory: $PROJECT_DIR"
echo "Config file: $CONFIG_FILE"
echo "Database directory: $DATABASE_DIR"

cd "$PROJECT_DIR"

# Start Fuseki server with configuration
"$FUSEKI_HOME/bin/fuseki-server" --config="$CONFIG_FILE" --port=3030

echo "Fuseki server stopped."
