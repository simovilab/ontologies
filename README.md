# Ontology Development Project

This project provides a complete setup for developing RDF/OWL ontologies using Turtle syntax and SPARQL queries with Apache Jena Fuseki as the triple store.

## Project Structure

```
ontology/
├── src/                    # Ontology source files
│   └── ontology.ttl       # Main ontology file
├── sparql/                # SPARQL queries organized by type
│   ├── queries/           # SELECT queries
│   ├── updates/           # INSERT/DELETE/UPDATE queries
│   └── constructs/        # CONSTRUCT queries
├── data/                  # Data files
│   ├── raw/               # Raw input data
│   ├── processed/         # Processed/cleaned data
│   └── examples/          # Example data files
├── config/                # Configuration files
│   └── fuseki-config.ttl  # Fuseki server configuration
├── scripts/               # Utility scripts
│   ├── start-fuseki.sh    # Start Fuseki server
│   ├── load-data.sh       # Load data into Fuseki
│   └── validate.sh        # Validation scripts
├── tests/                 # Test files
├── docs/                  # Documentation
└── databases/            # Fuseki database files (auto-created)
```

## Prerequisites

1. **Apache Jena Fuseki**: Download from [Apache Jena Downloads](https://jena.apache.org/download/)
2. **Java 8+**: Required for running Fuseki
3. **curl**: For loading data and testing queries

## Setup Instructions

### 1. Install Apache Jena Fuseki

```bash
# Download and extract Fuseki
wget https://dlcdn.apache.org/jena/binaries/apache-jena-fuseki-4.9.0.tar.gz
tar -xzf apache-jena-fuseki-4.9.0.tar.gz
sudo mv apache-jena-fuseki-4.9.0 /opt/apache-jena-fuseki

# Set environment variable (add to your ~/.bashrc or ~/.zshrc)
export FUSEKI_HOME="/opt/apache-jena-fuseki"
```

### 2. Start the Fuseki Server

```bash
# Make scripts executable
chmod +x scripts/*.sh

# Start Fuseki server
./scripts/start-fuseki.sh
```

The server will start on `http://localhost:3030`

### 3. Load Your Ontology Data

```bash
# Load the main ontology and example data
./scripts/load-data.sh
```

### 4. Access the Fuseki Web Interface

Open your browser and navigate to:
- **Main interface**: http://localhost:3030
- **Dataset**: http://localhost:3030/ontology
- **SPARQL Query**: http://localhost:3030/ontology/sparql
- **SPARQL Update**: http://localhost:3030/ontology/update

## Development Workflow

### 1. Ontology Development

Edit your ontology in `src/ontology.ttl` using Turtle syntax:

```turtle
@prefix : <http://example.org/ontology#> .
@prefix owl: <http://www.w3.org/2002/07/owl#> .

# Define classes
:MyClass rdf:type owl:Class ;
    rdfs:label "My Class"@en .

# Define properties
:myProperty rdf:type owl:ObjectProperty ;
    rdfs:domain :MyClass ;
    rdfs:range :MyClass .
```

### 2. Testing with SPARQL

Use the example queries in the `sparql/` directory:

```bash
# Test a SELECT query
curl -X POST \
     -H "Content-Type: application/sparql-query" \
     -d @sparql/queries/select-examples.sparql \
     http://localhost:3030/ontology/sparql

# Execute an UPDATE query
curl -X POST \
     -H "Content-Type: application/sparql-update" \
     -d @sparql/updates/insert-examples.sparql \
     http://localhost:3030/ontology/update
```

### 3. Validation

```bash
# Validate your ontology
./scripts/validate.sh src/ontology.ttl
```

## SPARQL Query Examples

### SELECT Query
```sparql
PREFIX : <http://example.org/ontology#>

SELECT ?person ?name ?age
WHERE {
    ?person rdf:type :Person ;
            :hasName ?name ;
            :hasAge ?age .
}
```

### INSERT Query
```sparql
PREFIX : <http://example.org/ontology#>

INSERT DATA {
    :newPerson rdf:type :Person ;
               :hasName "New Person" ;
               :hasAge 25 .
}
```

### CONSTRUCT Query
```sparql
PREFIX : <http://example.org/ontology#>
PREFIX foaf: <http://xmlns.com/foaf/0.1/>

CONSTRUCT {
    ?person rdf:type foaf:Person ;
            foaf:name ?name .
}
WHERE {
    ?person rdf:type :Person ;
            :hasName ?name .
}
```

## Best Practices

### Ontology Development

1. **Use meaningful URIs**: Choose descriptive namespace URIs
2. **Add labels and comments**: Always provide rdfs:label and rdfs:comment
3. **Define domains and ranges**: Specify domains and ranges for properties
4. **Use existing vocabularies**: Reuse terms from FOAF, Schema.org, Dublin Core, etc.
5. **Version your ontology**: Use owl:versionInfo and proper versioning

### SPARQL Queries

1. **Use prefixes**: Define prefixes for readability
2. **Filter results**: Use FILTER for conditional logic
3. **Handle optional data**: Use OPTIONAL for properties that might not exist
4. **Order results**: Use ORDER BY for consistent result ordering
5. **Limit results**: Use LIMIT for large datasets

### Data Management

1. **Backup regularly**: Keep backups of your database
2. **Version control**: Use git for ontology and query files
3. **Test incrementally**: Test changes with small datasets first
4. **Document changes**: Maintain a changelog for ontology updates

## Troubleshooting

### Common Issues

1. **Fuseki won't start**:
   - Check Java installation: `java -version`
   - Verify FUSEKI_HOME path
   - Check port 3030 availability: `lsof -i :3030`

2. **Data loading fails**:
   - Verify Fuseki is running
   - Check file paths in load script
   - Validate Turtle syntax

3. **SPARQL queries fail**:
   - Check namespace prefixes
   - Verify data exists with simple queries
   - Test syntax in Fuseki web interface

### Useful Commands

```bash
# Check if Fuseki is running
curl http://localhost:3030/$/ping

# Get dataset statistics
curl http://localhost:3030/$/stats/ontology

# Clear all data (DANGEROUS!)
curl -X POST http://localhost:3030/ontology/update \
     -d "DELETE WHERE { ?s ?p ?o }"
```

## Resources

- [Apache Jena Documentation](https://jena.apache.org/documentation/)
- [SPARQL 1.1 Specification](https://www.w3.org/TR/sparql11-query/)
- [OWL 2 Web Ontology Language](https://www.w3.org/TR/owl2-overview/)
- [Turtle Specification](https://www.w3.org/TR/turtle/)
- [Protégé Ontology Editor](https://protege.stanford.edu/)

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## Support

For questions and support, please open an issue in the GitHub repository.
