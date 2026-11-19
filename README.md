# Enterprise Terraform CI/CD Automation on Azure DevOps

[![Terraform](https://img.shields.io/badge/IaC-Terraform_v1.5+-623CE4?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![Azure DevOps](https://img.shields.io/badge/CI%2FCD-Azure_Pipelines-2560E0?logo=azuredevops&logoColor=white)](https://dev.azure.com/)
[![OIDC](https://img.shields.io/badge/Auth-Workload_Identity_Federation-0078D4?logo=microsoftazure&logoColor=white)](https://learn.microsoft.com/en-us/azure/devops/pipelines/library/service-endpoints-workload-identity-federation)
[![Security](https://img.shields.io/badge/Security-Gitleaks_%26_Checkov-success?logo=shield&logoColor=white)](https://checkov.io/)

A production-ready, enterprise-grade **Terraform CI/CD Automation System** utilizing Azure DevOps YAML pipelines, passwordless Workload Identity Federation (OIDC), multi-layer quality gates (Gitleaks, TFLint, Checkov), immutable plan artifacts, and manual approval gates.

---

## 1. Pipeline Architecture Blueprint

```mermaid
flowchart TD
    subgraph Git["Git Branching & PR Governance"]
        Dev["DevOps Engineer"] -->|"git checkout -b feature/xyz"| FeatureBranch["Feature Branch"]
        FeatureBranch -->|"git commit & push"| PR["Pull Request to main"]
    end

    subgraph PR_Stage["PR Validation Pipeline (Automated Quality Gates)"]
        PR --> Gitleaks["1. Gitleaks (Secret Detection)"]
        Gitleaks --> TF_Fmt["2. Terraform fmt (Code Style)"]
        TF_Fmt --> TFLint["3. TFLint (Azure Ruleset)"]
        TFLint --> Checkov["4. Checkov (IaC Security & Compliance)"]
        Checkov --> PR_Pass{"All Quality Gates Passed?"}
        PR_Pass -->|"No"| PR_Reject["Block PR Merge"]
        PR_Pass -->|"Yes"| PeerReview["Peer Review & PR Approval"]
    end

    subgraph CD_Stage["Deployment Release Pipeline (main branch)"]
        PeerReview -->|"Merge to main"| Trigger["Trigger Main Pipeline"]
        
        subgraph Stage_Plan["Stage 1: Terraform Plan"]
            Trigger --> OIDC_Plan["OIDC Auth via Service Connection"]
            OIDC_Plan --> TF_Init["Terraform Init (Remote Azure Blob State)"]
            TF_Init --> TF_Plan["Terraform Plan (-out=tfplan)"]
            TF_Plan --> Publish_Artifact["Publish Plan Artifact to Azure DevOps"]
        end

        subgraph Stage_Approval["Stage 2: Environment Approval Gate"]
            Publish_Artifact --> Env_Gate["Production Environment Checks"]
            Env_Gate --> Approver{"Lead Architect Approval"}
            Approver -->|"Rejected"| CancelDeploy["Deploy Aborted"]
        end

        subgraph Stage_Apply["Stage 3: Terraform Apply"]
            Approver -->|"Approved"| Download_Artifact["Download Verified tfplan"]
            Download_Artifact --> OIDC_Apply["OIDC Auth to Target Subscription"]
            OIDC_Apply --> TF_Apply["Terraform Apply tfplan"]
            TF_Apply --> Apply_Success{"Apply Successful?"}
            Apply_Success -->|"Yes"| State_Committed["Azure Resources Deployed & State Updated"]
            Apply_Success -->|"No"| Rollback["Initiate Automated Rollback Runbook"]
        end
    end

    classDef devStyle fill:#0f172a,stroke:#38bdf8,stroke-width:2px,color:#ffffff;
    classDef prStyle fill:#1e1b4b,stroke:#818cf8,stroke-width:1.5px,color:#ffffff;
    classDef planStyle fill:#042f2e,stroke:#2dd4bf,stroke-width:1.5px,color:#ffffff;
    classDef appStyle fill:#3b0764,stroke:#c084fc,stroke-width:1.5px,color:#ffffff;
    classDef failStyle fill:#450a0a,stroke:#f87171,stroke-width:1.5px,color:#ffffff;

    class Dev,FeatureBranch,PR devStyle;
    class Gitleaks,TF_Fmt,TFLint,Checkov,PR_Pass,PeerReview prStyle;
    class OIDC_Plan,TF_Init,TF_Plan,Publish_Artifact planStyle;
    class Env_Gate,Approver,Download_Artifact,OIDC_Apply,TF_Apply,State_Committed appStyle;
    class PR_Reject,CancelDeploy,Rollback failStyle;
```

---

## 2. Passwordless Authentication: Workload Identity Federation (OIDC)

No secret keys or passwords are stored in pipeline configurations or service connections.

```mermaid
sequenceDiagram
    autonumber
    participant Agent as Azure DevOps Pipeline Agent
    participant AzDevOps as Azure DevOps Token Service
    participant EntraID as Microsoft Entra ID (Azure AD)
    participant ARM as Azure Resource Manager (ARM)

    Agent->>AzDevOps: 1. Request federated OIDC token (job-scoped)
    AzDevOps-->>Agent: 2. Return short-lived signed JWT ID token
    Agent->>EntraID: 3. Exchange JWT ID token for Azure Access Token
    EntraID->>EntraID: 4. Validate claims (Issuer, Subject, Audience)
    EntraID-->>Agent: 5. Return short-lived ARM Access Token (60 mins)
    Agent->>ARM: 6. Execute Terraform Plan / Apply operations
    ARM-->>Agent: 7. Resource provisioning operations executed
```

---

## 3. Key Pipeline Capabilities

- **Automated Pull Request Validation**:
  - Gitleaks detects any leaked API tokens or credentials before merge.
  - `terraform fmt -check` enforces canonical formatting standard across engineering teams.
  - Checkov performs deep security checks against CIS Azure Benchmarks.
- **Immutable Plan Artifacts**:
  - Plans are compiled and locked as binary `tfplan` artifacts during Stage 2.
  - Stage 3 strictly executes the pre-compiled plan, preventing configuration drift between review and deployment.
- **Environment Approval Gates**:
  - Requires designated Senior DevOps / Cloud Architect sign-off within the Azure DevOps UI before production changes execute.
- **State Locking & Concurrency Control**:
  - Remote state hosted on Azure Blob Storage with automated lease-based locking to avoid race conditions.

---

## 4. Repository Structure

```
terraform-azuredevops-cicd/
├── architecture/
│   └── architecture.md            # Detailed pipeline & OIDC diagrams
├── docs/
│   ├── deployment-guide.md        # Step-by-step OIDC and pipeline setup
│   ├── troubleshooting.md         # State lock, OIDC and artifact troubleshooting
│   └── interview-questions.md     # In-depth architectural questions and answers
├── pipelines/
│   ├── azure-pipelines.yml        # Master multi-stage pipeline definition
│   └── templates/
│       ├── pr-validation.yml      # Reusable PR static analysis template
│       ├── terraform-plan.yml     # Reusable plan artifact generation template
│       └── terraform-apply.yml    # Reusable approved deployment template
├── scripts/
│   ├── gitleaks-scan.sh           # Local pre-commit secret detection
│   ├── tflint-check.sh            # Local static linter execution
│   └── rollback-plan.sh           # Automated rollback runbook
└── terraform/
    ├── main.tf                    # Root composition
    ├── variables.tf               # Input variable declarations
    ├── outputs.tf                 # Output declarations
    ├── providers.tf               # Providers and remote backend config
    ├── terraform.tfvars.example   # Sample input values
    └── modules/
        └── core_infrastructure/   # Key Vault, Storage, Log Analytics & Diag
```

---

## 5. Deployment & Execution Instructions

1. **Configure Service Connection**: Set up an Azure Resource Manager Service Connection in Azure DevOps utilizing Workload Identity Federation (OIDC).
2. **Configure Pipeline Environment**: Create `production-cloud-infrastructure` with manual approval checks.
3. **Commit & Push**:
   ```bash
   git checkout -b feature/core-infra
   git add .
   git commit -m "feat: configure core foundation resources"
   git push origin feature/core-infra
   ```
4. **Review PR Quality Gates**: Review automated Checkov and Gitleaks reports on the Pull Request.
5. **Approve Production Apply**: Review the plan artifact in Azure DevOps and click **Approve** to execute changes.

---

## 6. Author

**Firdous Warsi** — *Azure DevOps Engineer*  
- GitHub: [@firdouswarsi](https://github.com/firdouswarsi)
- Specialized in Azure Cloud Architecture, Infrastructure as Code & CI/CD Security.
