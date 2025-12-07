#!/bin/bash

# Configuration
NAMESPACE="trash-collector"
DEPLOYMENT_NAME="trash-collector"
SERVICE_NAME="trash-collector-service"
LOCAL_PORT=8081
REMOTE_PORT=80
BASE_URL="http://localhost:${LOCAL_PORT}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Helper function for logging
log_info() {
    echo -e "${GREEN}[INFO] $1${NC}"
}

log_error() {
    echo -e "${RED}[ERROR] $1${NC}"
}

# Cleanup function to kill port-forwarding
cleanup() {
    log_info "Cleaning up..."
    if [ ! -z "$PF_PID" ]; then
        kill $PF_PID > /dev/null 2>&1 || true
    fi
}
trap cleanup EXIT

# 1. Verification: Check Deployment Status
log_info "Step 1: Verifying deployment rollout..."
if ! kubectl rollout status deployment/$DEPLOYMENT_NAME -n $NAMESPACE --timeout=60s; then
    log_error "Deployment failed to roll out."
    echo "--- Pod Logs ---"
    kubectl logs -l app=trash-collector -n $NAMESPACE --tail=50 --all-containers=true
    exit 1
fi
log_info "Deployment is successfully rolled out."

# 2. Verification: Check Pod Status
log_info "Step 2: Checking if all pods are Running..."
# Wait for all pods to be in Running state.
# We loop briefly to ensure readiness (rollout status covers most of this, but readiness probes are key)
MAX_RETRIES=10
COUNT=0
while [ $COUNT -lt $MAX_RETRIES ]; do
    NOT_READY=$(kubectl get pods -l app=trash-collector -n $NAMESPACE -o jsonpath='{range .items[*]}{.status.containerStatuses[*].ready}{"\n"}{end}' | grep -v "true")
    if [ -z "$NOT_READY" ]; then
        break
    fi
    echo "Waiting for pods to be ready... ($COUNT/$MAX_RETRIES)"
    sleep 3
    COUNT=$((COUNT + 1))
done

if [ ! -z "$NOT_READY" ]; then
    log_error "Timeout waiting for pods to be ready."
    kubectl get pods -l app=trash-collector -n $NAMESPACE
    exit 1
fi
log_info "All pods are running and ready."

# 3. Connectivity: Port Forwarding
log_info "Step 3: Establishing port-forward to service/$SERVICE_NAME..."
kubectl port-forward svc/$SERVICE_NAME $LOCAL_PORT:$REMOTE_PORT -n $NAMESPACE > /dev/null 2>&1 &
PF_PID=$!
sleep 3 # Give it a moment to establish

# Verify port forward is active by checking the PID or simple check
if ! kill -0 $PF_PID > /dev/null 2>&1; then
    log_error "Port-forward failed to start."
    exit 1
fi

# 4. Functional Testing: Health Check
log_info "Step 4: Testing /health endpoint..."
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" $BASE_URL/health)
RESPONSE_BODY=$(curl -s $BASE_URL/health)

if [[ "$HTTP_STATUS" == "200" ]]; then
    if [[ "$RESPONSE_BODY" == *"status"* && "$RESPONSE_BODY" == *"ok"* ]]; then
        log_info "PASS: /health returned 200 and valid JSON."
    else
        log_error "FAIL: /health returned 200 but unexpected body: $RESPONSE_BODY"
        exit 1
    fi
else
    log_error "FAIL: /health returned status $HTTP_STATUS"
    echo "--- Pod Logs ---"
    kubectl logs -l app=trash-collector -n $NAMESPACE --tail=20
    exit 1
fi

# 5. Functional Testing: Collect Endpoint
log_info "Step 5: Testing /collect endpoint (Business Logic)..."
# Using POST as per app definition
HTTP_STATUS=$(curl -s -X POST -o /dev/null -w "%{http_code}" $BASE_URL/collect)
RESPONSE_BODY=$(curl -s -X POST $BASE_URL/collect)

if [[ "$HTTP_STATUS" == "200" ]]; then
    if [[ "$RESPONSE_BODY" == *"Trash collected successfully"* ]]; then
        log_info "PASS: /collect returned 200 and success message."
    else
        log_error "FAIL: /collect returned 200 but unexpected body: $RESPONSE_BODY"
        exit 1
    fi
else
    log_error "FAIL: /collect returned status $HTTP_STATUS"
    exit 1
fi

log_info "SUCCESS: All End-to-End tests passed!"
exit 0
