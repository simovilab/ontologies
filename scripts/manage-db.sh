#!/bin/bash

# Database management script for Fuseki
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DATABASE_DIR="$PROJECT_DIR/databases"
BACKUP_DIR="$PROJECT_DIR/backups"
FUSEKI_URL="http://localhost:3030"
DATASET="ontology"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# Function to show usage
show_usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  backup              Create a backup of the current database"
    echo "  restore <file>      Restore database from backup file"
    echo "  clear               Clear all data from the database (WARNING: destructive)"
    echo "  stats               Show database statistics"
    echo "  export <format>     Export data in specified format (turtle, rdf, nt)"
    echo "  list-backups        List available backup files"
    echo "  health-check        Check if Fuseki server is running and accessible"
    echo ""
    echo "Examples:"
    echo "  $0 backup"
    echo "  $0 restore backups/backup_2025-08-26_10-30.ttl"
    echo "  $0 export turtle > my_ontology.ttl"
    echo "  $0 stats"
}

# Function to check if Fuseki is running
check_fuseki() {
    if ! curl -s "$FUSEKI_URL/\$/ping" >/dev/null 2>&1; then
        echo "Error: Fuseki server is not running or not accessible at $FUSEKI_URL"
        echo "Please start the server first: ./scripts/start-fuseki.sh"
        return 1
    fi
    return 0
}

# Function to create backup
backup_database() {
    if ! check_fuseki; then
        return 1
    fi
    
    local timestamp=$(date +"%Y-%m-%d_%H-%M")
    local backup_file="$BACKUP_DIR/backup_${timestamp}.ttl"
    
    echo "Creating backup..."
    
    curl -s -H "Accept: text/turtle" \
         "$FUSEKI_URL/$DATASET/data?default" \
         -o "$backup_file"
    
    if [ $? -eq 0 ] && [ -s "$backup_file" ]; then
        echo "Backup created successfully: $backup_file"
        
        # Compress backup if it's large
        local file_size=$(wc -c < "$backup_file")
        if [ $file_size -gt 1048576 ]; then # 1MB
            gzip "$backup_file"
            echo "Backup compressed: ${backup_file}.gz"
        fi
        
        return 0
    else
        echo "Error: Failed to create backup"
        rm -f "$backup_file"
        return 1
    fi
}

# Function to restore from backup
restore_database() {
    local backup_file="$1"
    
    if [ -z "$backup_file" ]; then
        echo "Error: Please specify backup file"
        return 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        echo "Error: Backup file not found: $backup_file"
        return 1
    fi
    
    if ! check_fuseki; then
        return 1
    fi
    
    echo "Warning: This will clear all existing data and restore from backup."
    read -p "Are you sure? (y/N): " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Restore cancelled"
        return 0
    fi
    
    echo "Clearing existing data..."
    clear_database_silent
    
    echo "Restoring from backup: $backup_file"
    
    # Handle compressed files
    if [[ "$backup_file" == *.gz ]]; then
        gunzip -c "$backup_file" | curl -X POST \
             -H "Content-Type: text/turtle" \
             --data-binary @- \
             "$FUSEKI_URL/$DATASET/data?default"
    else
        curl -X POST \
             -H "Content-Type: text/turtle" \
             --data-binary @"$backup_file" \
             "$FUSEKI_URL/$DATASET/data?default"
    fi
    
    if [ $? -eq 0 ]; then
        echo "Restore completed successfully"
        return 0
    else
        echo "Error: Failed to restore from backup"
        return 1
    fi
}

# Function to clear database (with confirmation)
clear_database() {
    if ! check_fuseki; then
        return 1
    fi
    
    echo "WARNING: This will permanently delete all data in the database!"
    read -p "Are you sure? (y/N): " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Clear operation cancelled"
        return 0
    fi
    
    clear_database_silent
}

# Function to clear database (silent, no confirmation)
clear_database_silent() {
    echo "Clearing database..."
    curl -X POST \
         -H "Content-Type: application/sparql-update" \
         -d "DELETE WHERE { ?s ?p ?o }" \
         "$FUSEKI_URL/$DATASET/update" >/dev/null 2>&1
    
    if [ $? -eq 0 ]; then
        echo "Database cleared successfully"
        return 0
    else
        echo "Error: Failed to clear database"
        return 1
    fi
}

# Function to show database statistics
show_stats() {
    if ! check_fuseki; then
        return 1
    fi
    
    echo "=== Database Statistics ==="
    
    # Get total triple count
    local query="SELECT (COUNT(*) as ?count) WHERE { ?s ?p ?o }"
    local count=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                       --data-urlencode "query=$query" \
                       -H "Accept: application/sparql-results+json" | \
                  grep -o '"value":"[0-9]*"' | head -1 | grep -o '[0-9]*')
    
    echo "Total triples: ${count:-unknown}"
    
    # Get class counts
    local class_query="SELECT ?type (COUNT(*) as ?count) WHERE { ?s rdf:type ?type } GROUP BY ?type ORDER BY DESC(?count)"
    echo ""
    echo "Entity counts by type:"
    curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
         --data-urlencode "query=PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> $class_query" \
         -H "Accept: text/csv" | tail -n +2 | head -10
    
    # Database file size
    if [ -d "$DATABASE_DIR/ontology" ]; then
        local db_size=$(du -sh "$DATABASE_DIR/ontology" 2>/dev/null | cut -f1)
        echo ""
        echo "Database size on disk: ${db_size:-unknown}"
    fi
}

# Function to export data
export_data() {
    local format="$1"
    
    if ! check_fuseki; then
        return 1
    fi
    
    case "$format" in
        turtle|ttl)
            curl -s -H "Accept: text/turtle" \
                 "$FUSEKI_URL/$DATASET/data?default"
            ;;
        rdf|xml)
            curl -s -H "Accept: application/rdf+xml" \
                 "$FUSEKI_URL/$DATASET/data?default"
            ;;
        nt|ntriples)
            curl -s -H "Accept: application/n-triples" \
                 "$FUSEKI_URL/$DATASET/data?default"
            ;;
        jsonld|json)
            curl -s -H "Accept: application/ld+json" \
                 "$FUSEKI_URL/$DATASET/data?default"
            ;;
        *)
            echo "Error: Unsupported format: $format"
            echo "Supported formats: turtle, rdf, nt, jsonld"
            return 1
            ;;
    esac
}

# Function to list backups
list_backups() {
    echo "Available backups:"
    if [ -d "$BACKUP_DIR" ]; then
        ls -lh "$BACKUP_DIR"/*.ttl "$BACKUP_DIR"/*.ttl.gz 2>/dev/null || echo "No backups found"
    else
        echo "No backup directory found"
    fi
}

# Function to perform health check
health_check() {
    echo "=== Fuseki Health Check ==="
    
    # Check if server is running
    if curl -s "$FUSEKI_URL/\$/ping" >/dev/null 2>&1; then
        echo "✓ Fuseki server is running"
    else
        echo "✗ Fuseki server is not accessible"
        return 1
    fi
    
    # Check dataset
    if curl -s "$FUSEKI_URL/\$/datasets" | grep -q "$DATASET"; then
        echo "✓ Dataset '$DATASET' is available"
    else
        echo "✗ Dataset '$DATASET' not found"
        return 1
    fi
    
    # Check basic query functionality
    if curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
            --data-urlencode "query=SELECT * WHERE { ?s ?p ?o } LIMIT 1" \
            >/dev/null 2>&1; then
        echo "✓ SPARQL queries are working"
    else
        echo "✗ SPARQL queries are failing"
        return 1
    fi
    
    echo "✅ All checks passed"
    return 0
}

# Main script logic
case "$1" in
    backup)
        backup_database
        ;;
    restore)
        restore_database "$2"
        ;;
    clear)
        clear_database
        ;;
    stats)
        show_stats
        ;;
    export)
        export_data "$2"
        ;;
    list-backups)
        list_backups
        ;;
    health-check)
        health_check
        ;;
    *)
        show_usage
        exit 1
        ;;
esac
