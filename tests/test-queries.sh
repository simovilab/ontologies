#!/bin/bash

# Test script for SPARQL queries
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
FUSEKI_URL="http://localhost:3030"
DATASET="ontology"
TESTS_DIR="$PROJECT_DIR/tests"
SPARQL_DIR="$PROJECT_DIR/sparql"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Function to print test results
print_result() {
    local test_name="$1"
    local result="$2"
    local message="$3"
    
    TESTS_RUN=$((TESTS_RUN + 1))
    
    if [ "$result" = "PASS" ]; then
        echo -e "${GREEN}✓ PASS${NC}: $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}✗ FAIL${NC}: $test_name"
        if [ -n "$message" ]; then
            echo -e "  ${YELLOW}Error:${NC} $message"
        fi
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

# Function to check if Fuseki is running
check_fuseki() {
    if curl -s "$FUSEKI_URL/\$/ping" >/dev/null 2>&1; then
        return 0
    else
        echo -e "${RED}Error: Fuseki server is not running${NC}"
        echo "Please start the server: ./scripts/start-fuseki.sh"
        exit 1
    fi
}

# Function to run a SPARQL SELECT query and check if it returns results
test_select_query() {
    local test_name="$1"
    local query="$2"
    local expected_min_results="$3"
    
    local result=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                        --data-urlencode "query=$query" \
                        -H "Accept: application/sparql-results+json")
    
    if [ $? -ne 0 ]; then
        print_result "$test_name" "FAIL" "Query execution failed"
        return 1
    fi
    
    # Check if results contain bindings
    if echo "$result" | grep -q '"bindings"'; then
        local binding_count=$(echo "$result" | grep -o '"bindings":\[[^]]*\]' | grep -o '{[^}]*}' | wc -l)
        if [ "$binding_count" -ge "$expected_min_results" ]; then
            print_result "$test_name" "PASS"
        else
            print_result "$test_name" "FAIL" "Expected at least $expected_min_results results, got $binding_count"
        fi
    else
        print_result "$test_name" "FAIL" "No results returned"
    fi
}

# Function to run a SPARQL UPDATE query
test_update_query() {
    local test_name="$1"
    local query="$2"
    
    local result=$(curl -s -X POST \
                        -H "Content-Type: application/sparql-update" \
                        -d "$query" \
                        "$FUSEKI_URL/$DATASET/update")
    
    if [ $? -eq 0 ]; then
        print_result "$test_name" "PASS"
    else
        print_result "$test_name" "FAIL" "Update query failed"
    fi
}

# Function to run basic ontology tests
test_ontology_structure() {
    echo -e "\n${YELLOW}=== Testing Ontology Structure ===${NC}"
    
    # Test 1: Check if basic classes exist
    local query="PREFIX : <http://example.org/ontology#>
                 SELECT ?class WHERE { 
                     ?class rdf:type owl:Class . 
                     FILTER(?class IN (:Person, :Organization, :Location, :Entity))
                 }"
    test_select_query "Basic classes exist" "$query" 4
    
    # Test 2: Check if properties exist
    query="PREFIX : <http://example.org/ontology#>
           SELECT ?prop WHERE { 
               ?prop rdf:type ?propType . 
               FILTER(?propType IN (owl:ObjectProperty, owl:DatatypeProperty))
           }"
    test_select_query "Properties exist" "$query" 5
    
    # Test 3: Check class hierarchy
    query="SELECT ?subclass ?superclass WHERE { 
               ?subclass rdfs:subClassOf ?superclass . 
           }"
    test_select_query "Class hierarchy exists" "$query" 3
}

# Function to run data integrity tests
test_data_integrity() {
    echo -e "\n${YELLOW}=== Testing Data Integrity ===${NC}"
    
    # Test 1: Check if persons have names
    local query="PREFIX : <http://example.org/ontology#>
                 SELECT ?person WHERE { 
                     ?person rdf:type :Person . 
                     FILTER NOT EXISTS { ?person :hasName ?name }
                 }"
    local result=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                        --data-urlencode "query=$query" \
                        -H "Accept: application/sparql-results+json")
    
    if echo "$result" | grep -q '"bindings":\[\]'; then
        print_result "All persons have names" "PASS"
    else
        print_result "All persons have names" "FAIL" "Some persons missing names"
    fi
    
    # Test 2: Check employment relationships
    query="PREFIX : <http://example.org/ontology#>
           SELECT ?person ?org WHERE { 
               ?person :worksFor ?org . 
               ?person rdf:type :Person .
               ?org rdf:type :Organization .
           }"
    test_select_query "Employment relationships valid" "$query" 1
    
    # Test 3: Check location relationships
    query="PREFIX : <http://example.org/ontology#>
           SELECT ?entity ?location WHERE { 
               ?entity :locatedIn ?location . 
               ?location rdf:type :Location .
           }"
    test_select_query "Location relationships valid" "$query" 1
}

# Function to run query performance tests
test_query_performance() {
    echo -e "\n${YELLOW}=== Testing Query Performance ===${NC}"
    
    # Test complex query
    local query="PREFIX : <http://example.org/ontology#>
                 SELECT ?person ?name ?org ?orgName ?location ?locationName WHERE {
                     ?person rdf:type :Person ;
                             :hasName ?name ;
                             :worksFor ?org ;
                             :locatedIn ?location .
                     ?org :hasName ?orgName .
                     ?location :hasName ?locationName .
                 }"
    
    local start_time=$(date +%s%N)
    local result=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                        --data-urlencode "query=$query" \
                        -H "Accept: application/sparql-results+json")
    local end_time=$(date +%s%N)
    local duration=$(( (end_time - start_time) / 1000000 )) # Convert to milliseconds
    
    if [ $? -eq 0 ] && [ "$duration" -lt 1000 ]; then
        print_result "Complex query performance (<1s)" "PASS"
    else
        print_result "Complex query performance (<1s)" "FAIL" "Query took ${duration}ms"
    fi
}

# Function to run SPARQL syntax tests
test_sparql_syntax() {
    echo -e "\n${YELLOW}=== Testing SPARQL Query Syntax ===${NC}"
    
    # Test basic SELECT
    local query="SELECT * WHERE { ?s ?p ?o } LIMIT 10"
    test_select_query "Basic SELECT query" "$query" 1
    
    # Test with prefixes
    query="PREFIX : <http://example.org/ontology#>
           PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
           SELECT ?person WHERE { ?person rdf:type :Person } LIMIT 5"
    test_select_query "Query with prefixes" "$query" 1
    
    # Test OPTIONAL
    query="PREFIX : <http://example.org/ontology#>
           SELECT ?person ?age WHERE { 
               ?person rdf:type :Person . 
               OPTIONAL { ?person :hasAge ?age }
           }"
    test_select_query "OPTIONAL clause" "$query" 1
    
    # Test FILTER
    query="PREFIX : <http://example.org/ontology#>
           SELECT ?person ?age WHERE { 
               ?person rdf:type :Person ; 
                       :hasAge ?age . 
               FILTER(?age > 25)
           }"
    test_select_query "FILTER clause" "$query" 1
}

# Function to test CONSTRUCT queries
test_construct_queries() {
    echo -e "\n${YELLOW}=== Testing CONSTRUCT Queries ===${NC}"
    
    local query="PREFIX : <http://example.org/ontology#>
                 PREFIX foaf: <http://xmlns.com/foaf/0.1/>
                 CONSTRUCT { 
                     ?person rdf:type foaf:Person ; 
                             foaf:name ?name . 
                 } WHERE { 
                     ?person rdf:type :Person ; 
                             :hasName ?name . 
                 }"
    
    local result=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                        --data-urlencode "query=$query" \
                        -H "Accept: text/turtle")
    
    if [ $? -eq 0 ] && echo "$result" | grep -q "foaf:Person"; then
        print_result "CONSTRUCT query" "PASS"
    else
        print_result "CONSTRUCT query" "FAIL" "No valid Turtle output"
    fi
}

# Function to run update tests (be careful with these)
test_updates() {
    echo -e "\n${YELLOW}=== Testing UPDATE Operations ===${NC}"
    
    # Insert test data
    local query="PREFIX : <http://example.org/ontology#>
                 INSERT DATA { 
                     :testPerson rdf:type :Person ; 
                                 :hasName \"Test Person\" ; 
                                 :hasAge 25 . 
                 }"
    test_update_query "INSERT DATA" "$query"
    
    # Verify the insertion
    query="PREFIX : <http://example.org/ontology#>
           ASK { :testPerson rdf:type :Person }"
    local result=$(curl -s -G "$FUSEKI_URL/$DATASET/sparql" \
                        --data-urlencode "query=$query" \
                        -H "Accept: application/sparql-results+json")
    
    if echo "$result" | grep -q '"boolean":true'; then
        print_result "Verify INSERT" "PASS"
    else
        print_result "Verify INSERT" "FAIL" "Test data not found"
    fi
    
    # Clean up test data
    query="PREFIX : <http://example.org/ontology#>
           DELETE WHERE { :testPerson ?p ?o }"
    test_update_query "DELETE test data" "$query"
}

# Main test runner
main() {
    echo -e "${YELLOW}=== SPARQL Query Test Suite ===${NC}"
    echo "Testing against: $FUSEKI_URL/$DATASET"
    echo ""
    
    # Check if Fuseki is running
    check_fuseki
    
    # Run test suites
    test_ontology_structure
    test_data_integrity
    test_sparql_syntax
    test_construct_queries
    test_query_performance
    test_updates
    
    # Print summary
    echo -e "\n${YELLOW}=== Test Summary ===${NC}"
    echo "Tests run: $TESTS_RUN"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "\n${GREEN}✅ All tests passed!${NC}"
        exit 0
    else
        echo -e "\n${RED}❌ Some tests failed!${NC}"
        exit 1
    fi
}

# Show usage
show_usage() {
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help    Show this help message"
    echo ""
    echo "This script runs a comprehensive test suite for the ontology and SPARQL queries."
    echo "Make sure Fuseki is running and data is loaded before running tests."
}

# Check for help flag
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_usage
    exit 0
fi

# Run main function
main "$@"
