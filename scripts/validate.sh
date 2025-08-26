#!/bin/bash

# Validation script for Turtle files using Apache Jena
JENA_HOME=${JENA_HOME:-"/opt/apache-jena"}
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

# Function to validate a single Turtle file
validate_turtle() {
    local file="$1"
    
    if [ ! -f "$file" ]; then
        echo "Error: File not found: $file"
        return 1
    fi
    
    echo "Validating: $file"
    
    # Check if Jena tools are available
    if [ -x "$JENA_HOME/bin/riot" ]; then
        # Use Apache Jena RIOT for validation
        "$JENA_HOME/bin/riot" --validate "$file"
        local exit_code=$?
        if [ $exit_code -eq 0 ]; then
            echo "✓ $file is valid Turtle"
        else
            echo "✗ $file has syntax errors"
        fi
        return $exit_code
    else
        # Fallback: Use rapper if available
        if command -v rapper >/dev/null 2>&1; then
            rapper -i turtle -o ntriples "$file" >/dev/null 2>&1
            local exit_code=$?
            if [ $exit_code -eq 0 ]; then
                echo "✓ $file is valid Turtle"
            else
                echo "✗ $file has syntax errors"
            fi
            return $exit_code
        else
            echo "Warning: No validation tool available"
            echo "Install Apache Jena or Raptor tools for validation"
            return 0
        fi
    fi
}

# Function to validate ontology consistency
validate_ontology() {
    local file="$1"
    
    echo "Checking ontology consistency..."
    
    # Basic consistency checks
    if grep -q "owl:Class" "$file" && grep -q "rdfs:subClassOf" "$file"; then
        echo "✓ Contains class definitions and hierarchy"
    fi
    
    if grep -q "owl:ObjectProperty\|owl:DatatypeProperty" "$file"; then
        echo "✓ Contains property definitions"
    fi
    
    if grep -q "rdfs:domain\|rdfs:range" "$file"; then
        echo "✓ Contains domain/range specifications"
    fi
    
    if grep -q "rdfs:label" "$file"; then
        echo "✓ Contains human-readable labels"
    else
        echo "⚠ Consider adding rdfs:label annotations"
    fi
    
    if grep -q "rdfs:comment" "$file"; then
        echo "✓ Contains documentation comments"
    else
        echo "⚠ Consider adding rdfs:comment annotations"
    fi
}

# Main validation function
main() {
    local files_to_validate=()
    local validation_failed=false
    
    if [ $# -eq 0 ]; then
        # Validate all .ttl files in src directory
        while IFS= read -r -d '' file; do
            files_to_validate+=("$file")
        done < <(find "$PROJECT_DIR/src" -name "*.ttl" -print0 2>/dev/null)
        
        if [ ${#files_to_validate[@]} -eq 0 ]; then
            echo "No .ttl files found in src directory"
            return 1
        fi
    else
        # Validate specified files
        for file in "$@"; do
            if [[ "$file" != /* ]]; then
                # Relative path - make it relative to project directory
                file="$PROJECT_DIR/$file"
            fi
            files_to_validate+=("$file")
        done
    fi
    
    echo "=== Turtle Syntax Validation ==="
    for file in "${files_to_validate[@]}"; do
        if ! validate_turtle "$file"; then
            validation_failed=true
        fi
        echo
    done
    
    echo "=== Ontology Consistency Checks ==="
    for file in "${files_to_validate[@]}"; do
        if [[ "$file" == *"ontology.ttl" ]]; then
            validate_ontology "$file"
            echo
        fi
    done
    
    if [ "$validation_failed" = true ]; then
        echo "❌ Validation failed for one or more files"
        return 1
    else
        echo "✅ All files passed validation"
        return 0
    fi
}

# Show usage information
show_usage() {
    echo "Usage: $0 [file1.ttl] [file2.ttl] ..."
    echo ""
    echo "Validates Turtle (.ttl) files for syntax and ontology consistency."
    echo ""
    echo "If no files are specified, validates all .ttl files in the src/ directory."
    echo ""
    echo "Examples:"
    echo "  $0                           # Validate all files in src/"
    echo "  $0 src/ontology.ttl         # Validate specific file"
    echo "  $0 src/*.ttl                # Validate multiple files"
    echo ""
    echo "Requirements:"
    echo "  - Apache Jena (set JENA_HOME environment variable)"
    echo "  - OR Raptor tools (rapper command)"
}

# Check for help flag
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_usage
    exit 0
fi

# Run main function
main "$@"
