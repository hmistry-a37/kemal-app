# GitHub Actions Assume Role Setup

This guide shows you how to set up GitHub Actions to use AWS IAM roles instead of access keys for better security.

## 🔐 Why Use Assume Role?

**Benefits:**
- ✅ **More secure** - No long-lived access keys
- ✅ **Temporary credentials** - Automatically rotated
- ✅ **Fine-grained permissions** - Least privilege access
- ✅ **AWS best practice** - Recommended by AWS

## 🚀 Setup Steps

### Step 1: Create GitHub OIDC Provider in AWS

First, create the GitHub OIDC provider in your AWS account:

```bash
# Create OIDC provider for GitHub Actions
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1
```

### Step 2: Deploy IAM Role

Deploy the IAM role for GitHub Actions:

```bash
# Deploy the GitHub Actions role
aws cloudformation deploy \
  --template-file infrastructure/github-actions-role.yaml \
  --stack-name kemal-github-actions-role \
  --parameter-overrides \
    GitHubOrg=your-github-username \
    GitHubRepo=kemal \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

**Replace:**
- `your-github-username` with your actual GitHub username or organization
- `kemal` with your actual repository name

### Step 3: Get Role ARN

Get the role ARN to use in GitHub Secrets:

```bash
# Get the role ARN
aws cloudformation describe-stacks \
  --stack-name kemal-github-actions-role \
  --query 'Stacks[0].Outputs[?OutputKey==`GitHubActionsRoleArn`].OutputValue' \
  --output text
```

### Step 4: Configure GitHub Secrets

1. Go to your GitHub repository
2. Navigate to **Settings** → **Secrets and variables** → **Actions**
3. Add a new secret:
   - **Name**: `AWS_ROLE_ARN`
   - **Value**: The ARN from Step 3 (e.g., `arn:aws:iam::123456789012:role/kemal-github-actions-role-github-actions-role`)

### Step 5: Remove Old Secrets (if any)

If you previously set up access keys, you can now remove them:
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`

## 🔧 How It Works

### Before (Access Keys):
```yaml
- name: Configure AWS credentials
  uses: aws-actions/configure-aws-credentials@v4
  with:
    aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
    aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
    aws-region: us-east-1
```

### After (Assume Role):
```yaml
- name: Configure AWS credentials
  uses: aws-actions/configure-aws-credentials@v4
  with:
    role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
    aws-region: us-east-1
```

## 🛡️ Security Benefits

### Access Keys (Less Secure):
- ❌ Long-lived credentials
- ❌ Hard to rotate
- ❌ Can be compromised
- ❌ No automatic expiration

### Assume Role (More Secure):
- ✅ Temporary credentials (1 hour)
- ✅ Automatically rotated
- ✅ Web identity federation
- ✅ Fine-grained permissions
- ✅ No long-lived secrets

## 🔍 Troubleshooting

### Common Issues:

**"Access Denied" errors:**
- Check that the OIDC provider is created correctly
- Verify the GitHub org/repo in the role trust policy
- Ensure the role has the necessary permissions

**"Role not found" errors:**
- Verify the role ARN in GitHub Secrets
- Check that the CloudFormation stack deployed successfully

**"Invalid identity token" errors:**
- Ensure you're using the correct GitHub repository
- Check that the OIDC provider thumbprint is correct

### Debug Commands:

```bash
# Check if OIDC provider exists
aws iam list-open-id-connect-providers

# Check role details
aws iam get-role --role-name kemal-github-actions-role-github-actions-role

# Check role policy
aws iam list-attached-role-policies --role-name kemal-github-actions-role-github-actions-role
```

## 📋 Required Permissions

The IAM role includes permissions for:

- **ECR**: Push/pull Docker images
- **ECS**: Deploy and manage services
- **CloudWatch Logs**: Write application logs
- **IAM**: Pass roles to ECS tasks

## 🎯 Next Steps

After setting up assume role:

1. **Test the deployment** by pushing to your repository
2. **Monitor the workflow** in GitHub Actions
3. **Check AWS CloudTrail** to see the assume role calls
4. **Remove any old access keys** from your AWS account

## 🔗 Additional Resources

- [GitHub Actions OIDC Documentation](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
- [AWS IAM Roles Documentation](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles.html)
- [AWS Security Best Practices](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html) 