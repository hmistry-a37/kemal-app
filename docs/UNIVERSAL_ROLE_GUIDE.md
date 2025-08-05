# Universal GitHub Actions Role Guide

This guide explains how to use a **single, universal IAM role** for GitHub Actions across all your repositories instead of creating individual roles for each repository.

## 🎯 Why Universal Role?

### **Benefits:**
- ✅ **One role for all repositories** - No need to create individual roles
- ✅ **Centralized management** - Update permissions in one place
- ✅ **Easier maintenance** - Less infrastructure to manage
- ✅ **Consistent permissions** - All repos have the same access level
- ✅ **Cost effective** - Fewer IAM resources to manage

### **Use Cases:**
- Multiple repositories in the same AWS account
- Teams with many microservices
- Organizations with standardized deployment processes
- Projects that need consistent AWS access patterns

## 🚀 Quick Setup

### **Step 1: Deploy Universal Role**
```bash
# Deploy the universal role
./scripts/setup-universal-role.sh production

# Or for a specific environment
./scripts/setup-universal-role.sh staging
```

### **Step 2: Get Role ARN**
The script will output the role ARN. It will look like:
```
arn:aws:iam::123456789012:role/universal-github-actions-role-production
```

### **Step 3: Use in Any Repository**
Add this secret to **any** GitHub repository:
- **Name**: `AWS_ROLE_ARN`
- **Value**: The ARN from Step 2

## 🔧 How It Works

### **Trust Policy**
The universal role trusts **any GitHub repository** in your AWS account:
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::ACCOUNT:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": [
            "repo:*:ref:refs/heads/main",
            "repo:*:ref:refs/heads/develop",
            "repo:*:ref:refs/heads/master",
            "repo:*:ref:refs/pull/*",
            "repo:*:ref:refs/tags/*"
          ]
        }
      }
    }
  ]
}
```

### **Permissions**
The universal role includes **full AWS access** via AdministratorAccess policy:

#### **Complete AWS Access**
- **All AWS Services**: Full access to all AWS services and resources
- **All AWS Regions**: Access to all AWS regions
- **All AWS Actions**: Create, read, update, delete operations on all resources
- **IAM Management**: Full IAM permissions (with restrictions on the role itself)

#### **Supported Use Cases**
- **Container Services**: ECS, ECR, Fargate, EKS
- **Serverless**: Lambda, API Gateway, EventBridge, Step Functions
- **Databases**: RDS, DynamoDB, ElastiCache, DocumentDB
- **Storage**: S3, EFS, EBS, Glacier
- **Networking**: VPC, Route53, CloudFront, API Gateway
- **Compute**: EC2, ECS, Lambda, Batch, Lightsail
- **Security**: IAM, Secrets Manager, KMS, Certificate Manager
- **Monitoring**: CloudWatch, X-Ray, CloudTrail
- **Analytics**: Athena, Glue, Redshift, EMR
- **AI/ML**: SageMaker, Comprehend, Rekognition
- **And much more...**

## 📋 Repository Setup

### **For Any Repository**

1. **Add GitHub Secret**:
   ```
   Name: AWS_ROLE_ARN
   Value: arn:aws:iam::123456789012:role/universal-github-actions-role-production
   ```

2. **Use in Workflow**:
   ```yaml
   - name: Configure AWS credentials
     uses: aws-actions/configure-aws-credentials@v4
     with:
       role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
       aws-region: us-east-1
   ```

### **Example Workflows**

#### **ECS Deployment**
```yaml
name: Deploy to ECS

on:
  push:
    branches: [main, develop]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: us-east-1
      
      - name: Deploy to ECS
        run: |
          aws ecs update-service \
            --cluster my-cluster \
            --service my-service \
            --force-new-deployment
```

#### **Infrastructure Deployment**
```yaml
name: Deploy Infrastructure

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: us-east-1
      
      - name: Deploy CloudFormation
        run: |
          aws cloudformation deploy \
            --template-file infrastructure.yaml \
            --stack-name my-stack \
            --capabilities CAPABILITY_IAM
```

## 🔐 Security Considerations

### **Advantages**
- ✅ **Temporary credentials** - No long-lived access keys
- ✅ **Fine-grained permissions** - Only necessary AWS services
- ✅ **Audit trail** - All actions logged in CloudTrail
- ✅ **Automatic rotation** - Credentials expire automatically

### **Best Practices**
- 🔄 **Regular permission reviews** - Audit permissions quarterly
- 🔄 **Principle of least privilege** - Only grant necessary permissions
- 🔄 **Monitor usage** - Use CloudTrail to track role usage
- 🔄 **Environment separation** - Use different roles for different environments

### **Environment Strategy**
```bash
# Production environment
./scripts/setup-universal-role.sh production

# Staging environment  
./scripts/setup-universal-role.sh staging

# Development environment
./scripts/setup-universal-role.sh development
```

## 🛠️ Management

### **Update Permissions**
To add new permissions to the universal role:

1. **Update the CloudFormation template** (`universal-github-actions-role.yaml`)
2. **Redeploy the stack**:
   ```bash
   ./scripts/setup-universal-role.sh production
   ```
3. **All repositories automatically get the new permissions**

### **Monitor Usage**
```bash
# Check role usage in CloudTrail
aws logs filter-log-events \
  --log-group-name CloudTrail/DefaultLogGroup \
  --filter-pattern '{ $.userIdentity.arn = "arn:aws:iam::ACCOUNT:role/universal-github-actions-role-production" }'

# Check recent role assumptions
aws sts get-caller-identity
```

### **Troubleshooting**
```bash
# Check if role exists
aws iam get-role --role-name universal-github-actions-role-production

# Check role policies
aws iam list-attached-role-policies --role-name universal-github-actions-role-production

# Check inline policies
aws iam list-role-policies --role-name universal-github-actions-role-production
```

## 📊 Comparison: Individual vs Universal Roles

| Aspect | Individual Roles | Universal Role |
|--------|------------------|----------------|
| **Setup Time** | 5-10 minutes per repo | 5 minutes total |
| **Maintenance** | Update each role | Update one role |
| **Permissions** | Custom per repo | Standardized |
| **Security** | Repository-specific | Account-wide |
| **Scalability** | Limited | Unlimited |
| **Cost** | Higher (more resources) | Lower (fewer resources) |

## 🎯 When to Use Universal Role

### **Perfect For:**
- ✅ Organizations with many repositories
- ✅ Standardized deployment processes
- ✅ Teams with similar AWS access needs
- ✅ Projects requiring consistent permissions
- ✅ Rapid onboarding of new repositories

### **Consider Individual Roles When:**
- 🔄 Repositories need very different permissions
- 🔄 Strict security isolation is required
- 🔄 Different teams manage different AWS accounts
- 🔄 Compliance requires repository-specific roles

## 🚀 Getting Started

1. **Deploy the universal role**:
   ```bash
   ./scripts/setup-universal-role.sh production
   ```

2. **Copy the role ARN** from the output

3. **Add to any repository's secrets**:
   - Go to repository Settings → Secrets → Actions
   - Add `AWS_ROLE_ARN` with the role ARN

4. **Use in your workflows**:
   ```yaml
   - name: Configure AWS credentials
     uses: aws-actions/configure-aws-credentials@v4
     with:
       role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
       aws-region: us-east-1
   ```

That's it! Any repository can now use the same role for AWS deployments. 🎉 