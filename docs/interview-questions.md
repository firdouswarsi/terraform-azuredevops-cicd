# Technical Interview Preparation: Terraform CI/CD Automation

Professional reference questions and detailed answers regarding enterprise IaC CI/CD automation on Azure.

---

## 1. 2-Minute Architectural Pitch

> "In this project, I engineered a robust, automated Terraform CI/CD delivery framework using Azure DevOps YAML pipelines, Workload Identity Federation (OIDC), and multi-layer quality gates.
>
> All infrastructure changes start with Pull Requests where automated checks execute Gitleaks for secret detection, `terraform fmt`, TFLint, and Checkov for IaC security scanning. Once merged to `main`, a dedicated Plan stage generates a plan artifact authenticated via passwordless OIDC token exchange with Microsoft Entra ID. The pipeline pauses at an Azure DevOps Environment gate requiring designated senior peer review. Upon approval, the exact planned artifact is applied, preventing configuration drift and race conditions. Remote state is securely managed in Azure Blob Storage with automated lease locking."

---

## 2. Key Technical Questions & Answers

### Q1: Why use Workload Identity Federation (OIDC) instead of Azure Service Principal client secrets?
**Answer:**
Traditional service connections rely on client secrets with expiration dates (e.g., 1–2 years), creating operational overhead and the risk of unexpected pipeline outages. More critically, client secrets are sensitive credentials that can be compromised or exfiltrated. With OIDC, Azure DevOps requests a short-lived signed JWT ID token that Entra ID exchanges for a 60-minute Azure access token. No credentials are stored anywhere in Azure DevOps or source control.

### Q2: Why is publishing and downloading the `tfplan` artifact essential in enterprise pipelines?
**Answer:**
If you run `terraform apply` directly in the deployment stage without passing a plan artifact, Terraform calculates a fresh plan at apply time. If any resource changed out-of-band or another commit landed between the review and apply steps, unexpected changes could be deployed without peer review. Generating a compiled `tfplan` artifact in Stage 2, publishing it, and downloading it into Stage 3 guarantees that what was reviewed and approved is precisely what is applied to production.

### Q3: How do you handle merge conflicts and concurrent pipeline runs touching the same state?
**Answer:**
We rely on Azure Blob Storage lease-based state locking. When a pipeline runs `terraform plan` or `apply`, Terraform acquires a lease lock on the state blob. If another pipeline attempts an execution simultaneously, it receives a lock error and halts gracefully. Additionally, we configure Azure DevOps pipeline concurrency limits (`lockBehavior: sequential`) on production environments to queue deployment runs in order.

### Q4: If an automated Terraform Apply fails halfway through, how do you handle rollback?
**Answer:**
Terraform state is updated incrementally as resources are provisioned. In IaC, you cannot simply 'undo' an apply command because cloud resources may have already been provisioned or modified. Our strategy employs:
1. **Fix-forward** for minor configuration errors via an expedited hotfix branch and PR.
2. If service degradation occurs, we initiate our **Rollback Runbook** (`scripts/rollback-plan.sh`) to revert the Git commit on `main`, which generates an inverse plan to safely dismantle or revert the affected resources back to the last known healthy state under strict approval.
