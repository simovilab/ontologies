# Makefile for Ontology Development Project

# Variables
FUSEKI_URL = http://localhost:3030
DATASET = ontology
PROJECT_DIR = $(shell pwd)

# Default target
.PHONY: help
help:
	@echo "Ontology Development Project - Available Commands:"
	@echo ""
	@echo "Setup and Start:"
	@echo "  make start-fuseki    Start the Fuseki server"
	@echo "  make load-data       Load ontology and sample data"
	@echo "  make setup           Full setup (start server + load data)"
	@echo ""
	@echo "Development:"
	@echo "  make validate        Validate all Turtle files"
	@echo "  make test            Run SPARQL query tests"
	@echo "  make check           Run validation and tests"
	@echo ""
	@echo "Database Management:"
	@echo "  make backup          Create database backup"
	@echo "  make stats           Show database statistics"
	@echo "  make clear           Clear all data (WARNING: destructive!)"
	@echo "  make health-check    Check Fuseki server health"
	@echo ""
	@echo "Export and Import:"
	@echo "  make export-turtle   Export data as Turtle"
	@echo "  make export-rdf      Export data as RDF/XML"
	@echo "  make export-nt       Export data as N-Triples"
	@echo ""
	@echo "Documentation:"
	@echo "  make docs            Generate documentation"
	@echo "  make clean           Clean temporary files"

# Setup and start targets
.PHONY: start-fuseki
start-fuseki:
	@echo "Starting Fuseki server..."
	./scripts/start-fuseki.sh

.PHONY: load-data
load-data:
	@echo "Loading ontology data..."
	./scripts/load-data.sh

.PHONY: setup
setup: start-fuseki
	@echo "Waiting for server to start..."
	@sleep 5
	@make load-data

# Development targets
.PHONY: validate
validate:
	@echo "Validating Turtle files..."
	./scripts/validate.sh

.PHONY: test
test:
	@echo "Running SPARQL query tests..."
	./tests/test-queries.sh

.PHONY: check
check: validate test
	@echo "All checks completed."

# Database management targets
.PHONY: backup
backup:
	@echo "Creating database backup..."
	./scripts/manage-db.sh backup

.PHONY: stats
stats:
	@echo "Database statistics:"
	./scripts/manage-db.sh stats

.PHONY: clear
clear:
	@echo "Clearing database..."
	./scripts/manage-db.sh clear

.PHONY: health-check
health-check:
	@echo "Checking Fuseki health..."
	./scripts/manage-db.sh health-check

# Export targets
.PHONY: export-turtle
export-turtle:
	@echo "Exporting data as Turtle..."
	./scripts/manage-db.sh export turtle

.PHONY: export-rdf
export-rdf:
	@echo "Exporting data as RDF/XML..."
	./scripts/manage-db.sh export rdf

.PHONY: export-nt
export-nt:
	@echo "Exporting data as N-Triples..."
	./scripts/manage-db.sh export nt

# Query shortcuts
.PHONY: query-persons
query-persons:
	@echo "Querying all persons..."
	@curl -s -G "$(FUSEKI_URL)/$(DATASET)/sparql" \
		--data-urlencode "query=PREFIX : <http://example.org/ontology#> SELECT ?person ?name ?age WHERE { ?person rdf:type :Person ; :hasName ?name . OPTIONAL { ?person :hasAge ?age } }" \
		-H "Accept: text/csv"

.PHONY: query-organizations
query-organizations:
	@echo "Querying all organizations..."
	@curl -s -G "$(FUSEKI_URL)/$(DATASET)/sparql" \
		--data-urlencode "query=PREFIX : <http://example.org/ontology#> SELECT ?org ?name ?founded WHERE { ?org rdf:type :Organization ; :hasName ?name . OPTIONAL { ?org :foundedYear ?founded } }" \
		-H "Accept: text/csv"

.PHONY: query-employment
query-employment:
	@echo "Querying employment relationships..."
	@curl -s -G "$(FUSEKI_URL)/$(DATASET)/sparql" \
		--data-urlencode "query=PREFIX : <http://example.org/ontology#> SELECT ?person ?personName ?org ?orgName WHERE { ?person rdf:type :Person ; :hasName ?personName ; :worksFor ?org . ?org :hasName ?orgName }" \
		-H "Accept: text/csv"

# Documentation and cleanup
.PHONY: docs
docs:
	@echo "Generating documentation..."
	@mkdir -p docs
	@echo "# Ontology Statistics" > docs/stats.md
	@echo "" >> docs/stats.md
	@echo "Generated on: $$(date)" >> docs/stats.md
	@echo "" >> docs/stats.md
	@echo "## Classes" >> docs/stats.md
	@curl -s -G "$(FUSEKI_URL)/$(DATASET)/sparql" \
		--data-urlencode "query=PREFIX owl: <http://www.w3.org/2002/07/owl#> SELECT ?class ?label WHERE { ?class rdf:type owl:Class . OPTIONAL { ?class rdfs:label ?label } }" \
		-H "Accept: text/csv" >> docs/stats.md
	@echo "" >> docs/stats.md
	@echo "## Properties" >> docs/stats.md
	@curl -s -G "$(FUSEKI_URL)/$(DATASET)/sparql" \
		--data-urlencode "query=PREFIX owl: <http://www.w3.org/2002/07/owl#> SELECT ?prop ?type ?label WHERE { ?prop rdf:type ?type . FILTER(?type IN (owl:ObjectProperty, owl:DatatypeProperty)) OPTIONAL { ?prop rdfs:label ?label } }" \
		-H "Accept: text/csv" >> docs/stats.md
	@echo "Documentation generated in docs/"

.PHONY: clean
clean:
	@echo "Cleaning temporary files..."
	@find . -name "*.log" -type f -delete 2>/dev/null || true
	@find . -name "*.tmp" -type f -delete 2>/dev/null || true
	@find . -name ".DS_Store" -type f -delete 2>/dev/null || true
	@echo "Cleanup completed."

# Development convenience targets
.PHONY: dev-start
dev-start:
	@echo "Starting development environment..."
	@make setup
	@echo ""
	@echo "Development environment ready!"
	@echo "Fuseki Web UI: http://localhost:3030"
	@echo "SPARQL Endpoint: http://localhost:3030/ontology/sparql"
	@echo ""
	@echo "Quick commands:"
	@echo "  make query-persons        # List all persons"
	@echo "  make query-organizations  # List all organizations"
	@echo "  make stats               # Show database statistics"

.PHONY: dev-reset
dev-reset:
	@echo "Resetting development environment..."
	@make clear
	@make load-data
	@echo "Environment reset complete."

# CI/CD targets
.PHONY: ci-test
ci-test: validate test
	@echo "CI tests completed successfully."

.PHONY: install-deps
install-deps:
	@echo "Checking dependencies..."
	@command -v java >/dev/null 2>&1 || { echo >&2 "Java is required but not installed."; exit 1; }
	@command -v curl >/dev/null 2>&1 || { echo >&2 "curl is required but not installed."; exit 1; }
	@echo "All dependencies satisfied."
