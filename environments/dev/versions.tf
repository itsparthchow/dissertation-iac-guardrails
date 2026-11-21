terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0, < 5.0.0"
    }
  }

  # Uncomment and configure after running scripts/setup_remote_state.ps1:
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate-mgmt"
  #   storage_account_name = "<YOUR_REMOTE_STATE_STORAGE_ACCOUNT>"
  #   container_name       = "tfstate"
  #   key                  = "dev.terraform.tfstate"
  # }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}
