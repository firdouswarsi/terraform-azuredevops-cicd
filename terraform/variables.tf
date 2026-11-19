variable "project_name" {
  description = "Project name prefix."
  type        = string
  default     = "tf-cicd"
}

variable "environment" {
  description = "Environment identifier (dev, qa, prod)."
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default = {
    Project     = "terraform-azuredevops-cicd"
    Owner       = "Firdous Warsi"
    Environment = "Production"
    ManagedBy   = "AzureDevOps"
  }
}
