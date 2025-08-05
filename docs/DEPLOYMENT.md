# Kemal API Deployment Guide

This guide covers multiple strategies for deploying your Kemal application to AWS ECS Fargate.

## 🚀 Deployment Strategies

### 1. GitHub Actions (Recommended)
**Best for**: Teams using GitHub, automated deployments, CI/CD pipelines

**Features**:
- Automated testing and building
- Multi-environment deployments
- Pull request validation
- Manual deployment triggers
- Built-in security with GitHub secrets

**Setup**:
1. Add AWS credentials to GitHub Secrets:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`

2. Push to branches:
   - `develop` → Deploys to staging
   - `main` → Deploys to production

3. Manual deployment:
   - Go to Actions → Deploy to ECS Fargate → Run workflow

### 2. Manual Deployment Script
**Best for**: Quick deployments, debugging, one-off updates

**Usage**:
```bash
# Deploy to staging
./scripts/deploy.sh staging

# Deploy to production
./scripts/deploy.sh production

# Deploy with custom version
./scripts/deploy.sh staging v1.2.3
```

### 3. Makefile Commands
**Best for**: Development workflow, quick operations

**Usage**:
```bash
# Build locally
make build

# Run tests
make test

# Deploy to staging
make deploy-staging

# Deploy to production
make deploy-production

# Check status
make status

# View logs
make logs

# Health check
make health
```

## 🔧 Alternative CI/CD Options

### AWS CodePipeline
**Best for**: AWS-native teams, complex multi-stage pipelines

**Setup**:
```yaml
# .codepipeline/pipeline.yml
version: 0.2
phases:
  - name: Build
    actions:
      - name: Build
        action-type-id:
          category: Build
          owner: AWS
          provider: CodeBuild
        configuration:
          ProjectName: kemal-api-build
        input-artifacts:
          - name: SourceCode
        output-artifacts:
          - name: BuildOutput
```

### GitLab CI/CD
**Best for**: GitLab users, integrated DevOps

**Setup**:
```yaml
# .gitlab-ci.yml
stages:
  - test
  - build
  - deploy

test:
  stage: test
  image: crystallang/crystal:latest
  script:
    - cd app
    - shards install
    - crystal spec
    - crystal run bin/ameba

build:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  script:
    - docker build -t $ECR_REGISTRY/$ECR_REPOSITORY:$CI_COMMIT_SHA ./app
    - docker push $ECR_REGISTRY/$ECR_REPOSITORY:$CI_COMMIT_SHA

deploy:
  stage: deploy
  script:
    - aws ecs update-service --cluster kemal-api-staging --service kemal-api-staging-service
```

### Jenkins Pipeline
**Best for**: On-premise CI/CD, complex workflows

**Setup**:
```groovy
// Jenkinsfile
pipeline {
    agent any
    
    stages {
        stage('Test') {
            steps {
                sh 'cd app && crystal spec'
                sh 'cd app && crystal run bin/ameba'
            }
        }
        
        stage('Build') {
            steps {
                script {
                    docker.build("kemal-api:${env.BUILD_NUMBER}")
                }
            }
        }
        
        stage('Deploy') {
            steps {
                sh './scripts/deploy.sh staging'
            }
        }
    }
}
```

## 📋 Pre-deployment Checklist

### Infrastructure Setup
- [ ] AWS CloudFormation stack deployed
- [ ] ECR repository created
- [ ] ECS cluster and service configured
- [ ] Load balancer and target groups set up
- [ ] Security groups configured
- [ ] IAM roles and policies in place

### Application Setup
- [ ] Dockerfile optimized for production
- [ ] Health check endpoint implemented (`/health`)
- [ ] Environment variables configured
- [ ] Logging configured
- [ ] Error handling implemented
- [ ] Tests passing
- [ ] Linting passed

### Security Setup
- [ ] AWS credentials configured
- [ ] Secrets stored securely (GitHub Secrets, AWS Secrets Manager)
- [ ] Container runs as non-root user
- [ ] Security groups restrict access
- [ ] SSL/TLS configured (if using custom domain)

## 🔄 Deployment Process

### 1. Build Phase
```bash
# Build Docker image
docker build -t kemal-api:latest ./app

# Tag for ECR
docker tag kemal-api:latest $ECR_REGISTRY/kemal-api:$VERSION
```

### 2. Push Phase
```bash
# Login to ECR
aws ecr get-login-password | docker login --username AWS --password-stdin $ECR_REGISTRY

# Push image
docker push $ECR_REGISTRY/kemal-api:$VERSION
```

### 3. Deploy Phase
```bash
# Update task definition
aws ecs register-task-definition --cli-input-json task-definition.json

# Update service
aws ecs update-service --cluster kemal-api-staging --service kemal-api-staging-service --task-definition kemal-api-staging-task
```

### 4. Verification Phase
```bash
# Wait for service stability
aws ecs wait services-stable --cluster kemal-api-staging --services kemal-api-staging-service

# Health check
curl -f http://$ALB_DNS/health
```

## 🚨 Rollback Strategy

### Automatic Rollback
- ECS deployment circuit breaker enabled
- Automatic rollback on health check failures
- CloudWatch alarms for monitoring

### Manual Rollback
```bash
# Rollback to previous version
aws ecs update-service --cluster kemal-api-staging --service kemal-api-staging-service --task-definition kemal-api-staging-task:REVISION
```

## 📊 Monitoring and Observability

### CloudWatch Metrics
- CPU and memory utilization
- Request count and latency
- Error rates
- Health check status

### Logging
- Application logs in CloudWatch
- Access logs from ALB
- ECS task logs

### Alerts
- High CPU/memory usage
- Health check failures
- Error rate spikes
- Deployment failures

## 🔐 Security Best Practices

### Container Security
- Use minimal base images
- Run as non-root user
- Scan images for vulnerabilities
- Keep dependencies updated

### Network Security
- Use private subnets for containers
- Restrict security group rules
- Use VPC endpoints for AWS services
- Enable VPC flow logs

### Access Control
- Use IAM roles with least privilege
- Rotate access keys regularly
- Use AWS Secrets Manager for sensitive data
- Enable CloudTrail for audit logs

## 🎯 Environment-Specific Configurations

### Staging Environment
- Smaller instance sizes (256 CPU, 512MB RAM)
- Single AZ deployment
- Basic monitoring
- Auto-scaling: 1-2 instances

### Production Environment
- Larger instance sizes (512 CPU, 1024MB RAM)
- Multi-AZ deployment
- Enhanced monitoring and alerting
- Auto-scaling: 2-4 instances
- Custom domain with SSL

## 🚀 Quick Start Commands

```bash
# Initial setup
make dev-setup
make setup-aws

# Development workflow
make test
make build
make deploy-staging

# Production deployment
make deploy-production

# Monitoring
make status
make logs
make health
```

## 📞 Troubleshooting

### Common Issues

**Deployment fails**:
- Check ECS service events
- Verify task definition
- Check container logs
- Validate health check endpoint

**Service unhealthy**:
- Check application logs
- Verify health check configuration
- Check security group rules
- Validate environment variables

**High latency**:
- Check CPU/memory usage
- Review auto-scaling configuration
- Monitor network performance
- Check database connections (if applicable)

### Useful Commands
```bash
# Check ECS service status
aws ecs describe-services --cluster kemal-api-staging --services kemal-api-staging-service

# View task logs
aws logs tail /ecs/kemal-api-staging --follow

# Check ALB target health
aws elbv2 describe-target-health --target-group-arn $TARGET_GROUP_ARN

# Get service URL
make url
``` 