package main

import rego.v1

test_compliant_storage_passes if {
	count(deny) == 0 with input as {"resource_changes": [{
		"address": "module.secure_storage.azurerm_storage_account.this",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["create"],
			"after": {
				"location": "eastus",
				"min_tls_version": "TLS1_2",
				"allow_nested_items_to_be_public": false,
				"tags": {"Owner": "Parth", "Environment": "dev"},
			},
		},
	}]}
}

test_missing_owner_tag_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "azurerm_resource_group.dev",
		"type": "azurerm_resource_group",
		"change": {
			"actions": ["create"],
			"after": {
				"location": "eastus",
				"tags": {"Environment": "dev"},
			},
		},
	}]}
}

test_unapproved_region_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "azurerm_resource_group.dev",
		"type": "azurerm_resource_group",
		"change": {
			"actions": ["create"],
			"after": {
				"location": "brazilsouth",
				"tags": {"Owner": "Parth"},
			},
		},
	}]}
}

test_public_blob_and_weak_tls_denied if {
	count(deny) == 2 with input as {"resource_changes": [{
		"address": "module.secure_storage.azurerm_storage_account.this",
		"type": "azurerm_storage_account",
		"change": {
			"actions": ["create"],
			"after": {
				"location": "eastus",
				"min_tls_version": "TLS1_0",
				"allow_nested_items_to_be_public": true,
				"tags": {"Owner": "Parth"},
			},
		},
	}]}
}
