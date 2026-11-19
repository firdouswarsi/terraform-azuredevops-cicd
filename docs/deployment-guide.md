# Enterprise Deployment Guide: Terraform Azure DevOps CI/CD Automation

This guide describes how to configure Azure DevOps, establish Workload Identity Federation (OIDC) with Microsoft Entra ID, configure pipeline environments with approval checks, and execute automated deployments.

---

## 1. Prerequisites

1. **Azure DevOps Organization & Project**: Administrative access to configure Service Connections and Environments.
2. **Azure Subscription**: Owner permissions on target subscription or resource group.
3. **Microsoft Entra ID**: Permissions to create or configure App Registrations.

---

## 2. Workload Identity Federation (OIDC) Configuration

Workload Identity Federation removes the necessity of saving rotating secrets in Azure DevOps.

### Step 1: Create Microsoft Entra App Registration
```bash
APP_NAME="sp-azure-devops-oidc"
APP_ID=$(az ad app create --display-name $APP_NAME --query appId -o tsv)
SP_ID=$(az ad sp create --id $APP_ID --query id -o tsv)
```

### Step 2: Assign Azure RBAC Permissions
Grant Contributor and User Access Administrator permissions on the target subscription:
```bash
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
az role assignment create --assignee-object-id $SP_ID --role "Contributor" --scope "/subscriptions/$SUBSCRIPTION_ID"
```

### Step 3: Configure Federated Credential
Link the Azure DevOps pipeline identity to the Entra ID application:
```bash
az ad app federated-credential create --id $APP_ID --parameters '{
    "name": "azdevops-main-branch-cred",
    "issuer": "https://vstoken.dev.azure.com/<AZURE_DEVOPS_ORG_GUID>",
    "subject": "sc://<ORG_NAME>/<PROJECT_NAME>/sc-azure-devops-oidc",
    "description": "Federated credential for Azure DevOps main branch",
    "audiences": ["api://AzureADTokenExchange"]
}'
```

---

## 3. Azure DevOps Environment Configuration

1. In Azure DevOps, navigate to **Pipelines** -> **Environments**.
2. Click **New Environment** and enter `production-cloud-infrastructure`.
3. Select **Approvals and checks** -> **Approvals**.
4. Add the **Technical Lead** or **Infrastructure Reviewers** as mandatory approvers.
5. Enable **Control options** to enforce branch protection (`refs/heads/main` only).

---

## 4. Pipeline Execution Workflow

1. A developer creates a branch `feature/storage-upgrade` and pushes commits.
2. An automated Pull Request trigger runs **Stage 1 (Quality Gates)**:
   - Gitleaks detects any embedded tokens or passwords.
   - `terraform fmt -check` validates indentation and syntax.
   - `checkov` verifies compliance against CIS benchmarks.
3. The PR is reviewed, approved, and merged into `main`.
4. The deployment pipeline triggers on `main`:
   - **Stage 2**: Generates a cryptographically locked `tfplan` artifact.
   - **Stage 3**: Pipeline pauses at the `production-cloud-infrastructure` environment approval gate.
   - Approver reviews the plan summary and approves.
   - Agent applies the exact `tfplan` artifact and updates the remote state blob.
