# Exercises — Module 01: Subscription Governance

> Prereq: module 00 + 01 deployed. Run `../scripts/validate/validate-01.sh` first.

## 🟢 Exercise 1.1 — Confirm policy enforcement

**Objective**: Prove the `deny-disallowed-locations` policy actually blocks
deployments to disallowed regions.

```bash
# Should succeed — eastus is allowed
az group create -n alzlab-test-eastus -l eastus

# Should FAIL with a policy violation — westeurope is not allowed
az group create -n alzlab-test-we -l westeurope
```

**Success criteria**: The second command exits non-zero with an error message
containing `RequestDisallowedByPolicy` and the policy assignment name.

**Why**: `enforcementMode: Default` is what makes a `deny` effect actually
block. A common gotcha is leaving `DoNotEnforce` on by accident — the
assignment still shows in compliance reports but no longer denies.

```bash
az group delete -n alzlab-test-eastus --yes
```

---

## 🟢 Exercise 1.2 — Audit compliance state

**Objective**: Read the compliance report for the audit assignment.

In the **Portal**: *Policy → Compliance*, filter to scope = your subscription,
find `Audit: Inherit CostCenter tag from RG`. Note the compliant / non-compliant counts.

CLI alternative:
```bash
az policy state list \
  --filter "PolicyAssignmentName eq 'audit-inherit-costcenter'" \
  --query "[].[resourceId,complianceState]" -o table | head -20
```

**Success criteria**: You can identify at least one non-compliant resource and
explain why it was flagged.

---

## 🟡 Exercise 1.3 — Switch the audit policy to enforce

**Objective**: Find where `enforcementMode` is set, change `audit-inherit-costcenter`
to use the `modify` effect instead of `audit`, redeploy, and observe behavior.

Hints:
- The built-in `Inherit a tag from the resource group if missing` policy
  (`ea3f2387-9b95-492a-a190-fcdc54f7b070`) supports a `Modify` effect via its
  `effect` parameter. You'll need to pass it explicitly.
- `Modify` requires a managed identity on the assignment + a role assignment
  (`Tag Contributor` typically). Bicep's `identity: { type: 'SystemAssigned' }`
  on the assignment + a `roleAssignments` resource scoped to the subscription.

<details><summary>💡 Hint — solution sketch</summary>

```bicep
resource inheritCostCenterAssignment 'Microsoft.Authorization/policyAssignments@2024-04-01' = {
  name: 'modify-inherit-costcenter'
  identity: { type: 'SystemAssigned' }
  location: location
  properties: {
    policyDefinitionId: inheritTagPolicyDefId
    parameters: {
      tagName:  { value: 'CostCenter' }
      tagValue: { value: costCenter }
    }
  }
}
resource raIdentityTagContrib 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(inheritCostCenterAssignment.id, 'Tag Contributor')
  properties: {
    principalId: inheritCostCenterAssignment.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions','4a9ae827-6dc8-4573-8ac7-8239d42aa03f')
  }
}
```

After deploy, trigger remediation:
```bash
az policy remediation create \
  --name fix-costcenter \
  --policy-assignment modify-inherit-costcenter
```
</details>

**Success criteria**: A non-compliant resource gets the `CostCenter` tag added
automatically after remediation.

**Why this matters**: Audit-only policy is observability. `Modify` and
`DeployIfNotExists` are how you actually self-heal a landing zone — the heart
of why ALZ ships hundreds of policies in its built-in initiative.

---

## 🔴 Exercise 1.4 — Operational scenario: a region exception

**Scenario**: Your team needs to deploy a single workload to West Europe for
GDPR data-residency reasons. The current `deny-disallowed-locations` blocks it.

**Task**: Design the *minimum-blast-radius* exception. Don't widen the policy
globally. Don't disable enforcement. Implement the change in Bicep.

<details><summary>Suggested approaches (multiple are valid)</summary>

1. **Scope override**: Create a new RG, assign the `Allowed locations`
   policy to that RG with West Europe added, and let the resource-group
   assignment override the subscription one. (Caveat: `deny` at parent
   wins over `allowed` at child — verify.)
2. **Exemption**: Create a `Microsoft.Authorization/policyExemptions` resource
   targeting the specific resource or RG with a `category: Waiver` and a
   description. This is the canonical "we know what we're doing" path.
3. **Parameter change**: Add West Europe to `listOfAllowedLocations` for the
   sub-scope assignment. (Worst option — opens the door for everyone.)

The right answer is **#2**. Exemptions are auditable, time-boxed (you can set
an expiration), and don't widen the policy.
</details>

**Success criteria**: A West Europe RG can be created without modifying the
global allowed-locations list, and the exemption shows up in compliance reports.
