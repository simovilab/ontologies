#!/bin/bash

# Script to load ontology data into Fuseki
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
FUSEKI_URL="http://localhost:3030"
DATASET="ontology"

echo "Loading ontology data into Fuseki..."

# Load the main ontology
echo "Loading main ontology..."
curl -X POST \
     -H "Content-Type: text/turtle" \
     --data-binary @"$PROJECT_DIR/src/ontology.ttl" \
     "$FUSEKI_URL/$DATASET/data?default"

# Load additional data files if they exist
if [ -d "$PROJECT_DIR/data/examples" ]; then
    for file in "$PROJECT_DIR/data/examples"/*.ttl; do
        if [ -f "$file" ]; then
            echo "Loading $(basename "$file")..."
            curl -X POST \
                 -H "Content-Type: text/turtle" \
                 --data-binary @"$file" \
                 "$FUSEKI_URL/$DATASET/data?default"
        fi
    done
fi

echo "Data loading complete!"
echo "You can now query the data at: $FUSEKI_URL/$DATASET/sparql"
