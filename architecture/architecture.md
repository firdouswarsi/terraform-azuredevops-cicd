# Enterprise Terraform CI/CD Automation Architecture

This document details the architectural design of the **Enterprise Terraform CI/CD Automation System (`terraform-azuredevops-cicd`)**, powered by Azure DevOps YAML Pipelines, Workload Identity Federation (OIDC), strict Git governance, static security analysis, and state locking.

---

## 1. End-to-End CI/CD Pipeline Architecture

```mermaid
flowchart TD
    subgraph Git["Git Branching & PR Governance"]
        Dev["DevOps Engineer"] -->|"git checkout -b feature/xyz"| FeatureBranch["Feature Branch"]
        FeatureBranch -->|"git commit & push"| PR["Pull Request to main"]
    end

    subgraph PR_Stage["PR Validation Pipeline (Automated Quality Gates)"]
        PR --> Gitleaks["1. Gitleaks (Secret Scanning)"]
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
            Env_Gate --> Approver{"Lead Architect / Tech Lead Approval"}
            Approver -->|"Rejected"| CancelDeploy["Deploy Aborted & Alert Sent"]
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

## 2. Workload Identity Federation (OIDC) Authentication Flow

Instead of storing long-lived, sensitive client secrets or certificate passwords inside Azure DevOps Service Connections, this pipeline implements **Workload Identity Federation (OIDC)** with Microsoft Entra ID.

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
    EntraID->>EntraID: 4. Validate subject (Issuer, Subject: repo/project/branch)
    EntraID-->>Agent: 5. Return short-lived ARM Access Token (valid 60 mins)
    Agent->>ARM: 6. Execute Terraform Plan / Apply with scoped RBAC permissions
    ARM-->>Agent: 7. Resource provisioning operations executed
```

---

## 3. Pipeline Quality Gates & Security Scanners

| Quality Gate | Tool | Execution Trigger | Failure Condition |
| :--- | :--- | :--- | :--- |
| **Secret Detection** | Gitleaks | Pull Request & Local Pre-commit | Any detected API keys, passwords, or tokens |
| **Formatting** | `terraform fmt` | Pull Request & Main | Unformatted Terraform files |
| **Static Syntax** | `terraform validate` | Pull Request & Main | Missing variables or type mismatches |
| **Best Practice Linting** | TFLint (azurerm ruleset) | Pull Request | Deprecated syntax or invalid resource arguments |
| **IaC Security Scanning** | Checkov | Pull Request & Main | HIGH or CRITICAL policy violations (e.g. unencrypted disks, public IPs) |
| **Plan Immutability** | Terraform Plan Artifact | Main Plan Stage | Differences between planned and applied states |
| **Human Review** | Azure DevOps Environment Approvals | Pre-Apply Stage | Manual rejection by designated Release Approver |

---

## 4. Rollback and Disaster Recovery Strategy

```mermaid
flowchart TD
    Failure["Deployment Failure Detected during Apply"] --> Step1["Step 1: Pipeline Logs Alert & Notifies DevOps Team"]
    Step1 --> Step2["Step 2: Inspect Error & Check Azure Activity Logs"]
    Step2 --> Decision{"Can fix forward immediately?"}
    Decision -->|"Yes (Quick fix)"| FixForward["Create Hotfix Branch -> PR -> Fast-track Plan & Apply"]
    Decision -->|"No (Degraded state)"| RevertCommit["Revert Git Commit on main branch"]
    RevertCommit --> TriggerRevertPlan["Pipeline generates Inverse Plan against current state"]
    TriggerRevertPlan --> RevertApproval["Approver verifies resource destruction/recreation plan"]
    RevertApproval --> ApplyRevert["Terraform Apply restores prior stable infrastructure baseline"]
```
