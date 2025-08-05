#!/bin/bash

# Kemal API Deployment Script
# Usage: ./scripts/deploy.sh [environment] [version]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT=${1:-staging}
VERSION=${2:-$(git rev-parse --short HEAD)}
AWS_REGION=${AWS_REGION:-us-east-1}
APP_NAME="kemal-api"

# Validate environment
if [[ ! "$ENVIRONMENT" =~ ^(staging|production)$ ]]; then
    echo -e "${RED}Error: Environment must be 'staging' or 'production'${NC}"
    exit 1
fi

echo -e "${BLUE}🚀 Deploying Kemal API to $ENVIRONMENT${NC}"
echo -e "${YELLOW}Version: $VERSION${NC}"
echo -e "${YELLOW}Region: $AWS_REGION${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${BLUE}📋 Checking prerequisites...${NC}"

if ! command_exists aws; then
    echo -e "${RED}❌ AWS CLI is not installed${NC}"
    exit 1
fi

if ! command_exists docker; then
    echo -e "${RED}❌ Docker is not installed${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity >/dev/null 2>&1; then
    echo -e "${RED}❌ AWS credentials not configured${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Prerequisites check passed${NC}"

# Get AWS account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REPOSITORY_URI="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$APP_NAME"
IMAGE_TAG="$ECR_REPOSITORY_URI:$VERSION"

echo -e "${BLUE}🔧 Building Docker image...${NC}"

# Build Docker image
cd app
docker build -t "$IMAGE_TAG" .

echo -e "${GREEN}✅ Docker image built successfully${NC}"

# Login to ECR
echo -e "${BLUE}🔐 Logging into ECR...${NC}"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REPOSITORY_URI"

# Push image to ECR
echo -e "${BLUE}📤 Pushing image to ECR...${NC}"
docker push "$IMAGE_TAG"

echo -e "${GREEN}✅ Image pushed to ECR successfully${NC}"

# Update ECS service
echo -e "${BLUE}🔄 Updating ECS service...${NC}"

# Get current task definition
TASK_DEFINITION_NAME="$APP_NAME-$ENVIRONMENT-task"
CURRENT_TASK_DEF=$(aws ecs describe-task-definition --task-definition "$TASK_DEFINITION_NAME" --region "$AWS_REGION")

# Create new task definition with updated image
NEW_TASK_DEF=$(echo "$CURRENT_TASK_DEF" | jq --arg IMAGE "$IMAGE_TAG" '.taskDefinition | .containerDefinitions[0].image = $IMAGE | del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .placementConstraints, .compatibilities, .registeredAt, .registeredBy)')

# Register new task definition
NEW_TASK_DEF_ARN=$(aws ecs register-task-definition --cli-input-json "$NEW_TASK_DEF" --region "$AWS_REGION" --query 'taskDefinition.taskDefinitionArn' --output text)

echo -e "${GREEN}✅ New task definition registered: $NEW_TASK_DEF_ARN${NC}"

# Update ECS service
SERVICE_NAME="$APP_NAME-$ENVIRONMENT-service"
CLUSTER_NAME="$APP_NAME-$ENVIRONMENT-cluster"

aws ecs update-service \
    --cluster "$CLUSTER_NAME" \
    --service "$SERVICE_NAME" \
    --task-definition "$NEW_TASK_DEF_ARN" \
    --region "$AWS_REGION"

echo -e "${GREEN}✅ ECS service updated successfully${NC}"

# Wait for service to be stable
echo -e "${BLUE}⏳ Waiting for service to be stable...${NC}"
aws ecs wait services-stable \
    --cluster "$CLUSTER_NAME" \
    --services "$SERVICE_NAME" \
    --region "$AWS_REGION"

echo -e "${GREEN}✅ Service is stable!${NC}"

# Get service URL
if [ "$ENVIRONMENT" = "production" ]; then
    # Try to get custom domain if configured
    ALB_DNS=$(aws cloudformation describe-stacks \
        --stack-name "kemal-api-$ENVIRONMENT" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
        --output text 2>/dev/null || echo "")
    
    if [ -n "$ALB_DNS" ]; then
        SERVICE_URL="http://$ALB_DNS"
    else
        SERVICE_URL="http://$ALB_DNS"
    fi
else
    ALB_DNS=$(aws cloudformation describe-stacks \
        --stack-name "kemal-api-$ENVIRONMENT" \
        --region "$AWS_REGION" \
        --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
        --output text 2>/dev/null || echo "")
    SERVICE_URL="http://$ALB_DNS"
fi

echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo -e "${BLUE}📊 Service URL: $SERVICE_URL${NC}"
echo -e "${BLUE}🔍 Health Check: $SERVICE_URL/health${NC}"
echo -e "${BLUE}📋 API Info: $SERVICE_URL/api/info${NC}"

# Test the deployment
echo -e "${BLUE}🧪 Testing deployment...${NC}"
sleep 10

if curl -f -s "$SERVICE_URL/health" >/dev/null; then
    echo -e "${GREEN}✅ Health check passed!${NC}"
else
    echo -e "${YELLOW}⚠️  Health check failed, service might still be starting...${NC}"
fi 