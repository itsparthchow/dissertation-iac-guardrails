package main

import rego.v1

# Approved Azure regions
approved_regions := {"eastus", "eastus2", "westus2", "centralindia", "uksouth"}

# 1. Owner tag must be present on all taggable resources
deny contains msg if {
	some rc in input.resource_changes
	rc.change.actions[_] in ["create", "update"]
	after := rc.change.after
	object.get(after, "tags", null) != null
	not after.tags.Owner
	msg := sprintf("Policy Violation [owner-tag]: Resource '%s' is missing mandatory 'Owner' tag.", [rc.address])
}

# 2. Resource location must be in approved Azure regions
deny contains msg if {
	some rc in input.resource_changes
	rc.change.actions[_] in ["create", "update"]
	after := rc.change.after
	loc := object.get(after, "location", "")
	loc != ""
	not lower(loc) in approved_regions
	msg := sprintf("Policy Violation [approved-region]: Resource '%s' uses unapproved region '%s'.", [rc.address, loc])
}

# 3. Storage accounts must disable public blob/nested item access
deny contains msg if {
	some rc in input.resource_changes
	rc.type == "azurerm_storage_account"
	rc.change.actions[_] in ["create", "update"]
	after := rc.change.after
	after.allow_nested_items_to_be_public == true
	msg := sprintf("Policy Violation [public-blob-access]: Storage account '%s' must set allow_nested_items_to_be_public = false.", [rc.address])
}

# 4. Storage accounts must enforce minimum TLS 1.2
deny contains msg if {
	some rc in input.resource_changes
	rc.type == "azurerm_storage_account"
	rc.change.actions[_] in ["create", "update"]
	after := rc.change.after
	after.min_tls_version != "TLS1_2"
	msg := sprintf("Policy Violation [tls-version]: Storage account '%s' must enforce min_tls_version = 'TLS1_2' (got '%v').", [rc.address, after.min_tls_version])
}
