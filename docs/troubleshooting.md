# Troubleshooting Guide: Terraform CI/CD Automation

This guide documents resolution steps for common issues encountered during automated Terraform pipeline runs in Azure DevOps.

---

## 1. Remote State Lock Contention (`Error: Error acquiring the state lock`)

### Symptoms:
```
Error: Error acquiring the state lock
Lock Info:
  ID:        e0bf53bb-9bc2-4c2f-b4df-834c7a2339d2
  Path:      tfstate/cicd-automation.terraform.tfstate
  Operation: OperationTypePlan
  Who:       vsts@agent-01
```

### Cause:
A previous pipeline run timed out, was cancelled prematurely, or network was terminated before the state lease was released.

### Resolution:
1. Verify no active pipeline is executing against the target state.
2. Force-unlock the state using the lock ID:
   ```bash
   terraform force-unlock <LOCK_ID>
   ```
3. Alternatively, break the blob lease directly using Azure CLI:
   ```bash
   az storage blob lease break \
     --account-name sttfstateenterprise01 \
     --container-name tfstate \
     --blob-name cicd-automation.terraform.tfstate
   ```

---

## 2. Workload Identity Federation (OIDC) Token Exchange Failure

### Symptoms:
```
AADSTS70021: No matching federated identity record found for presented assertion.
```

### Cause:
Mismatch between the claims in the Azure DevOps JWT token and the configured federated credential in Microsoft Entra ID.

### Resolution:
1. Inspect the Azure DevOps Service Connection name and Project name.
2. Confirm the subject format in Entra ID matches:
   `sc://<organization-name>/<project-name>/<service-connection-name>`
3. Ensure the audience is exactly `api://AzureADTokenExchange`.

---

## 3. Plan-Apply Hash Drift or Expired Plan Artifact

### Symptoms:
```
Error: Saved plan is stale
The given plan file can no longer be applied because the state was changed by another operation.
```

### Cause:
An out-of-band change occurred, or another engineer merged a separate PR between the time the plan artifact was generated and the time it was approved.

### Resolution:
1. Re-run the pipeline from the plan stage to generate an updated `tfplan` against current state.
2. Never disable plan artifact usage (applying arbitrary code directly in Stage 3 introduces drift risk).
