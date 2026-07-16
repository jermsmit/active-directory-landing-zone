# Enable the Active Directory Recycle Bin

The AD Recycle Bin is disabled by default on new forests. Without it, restoring an accidentally deleted OU or group requires booting a Domain Controller into Directory Services Restore Mode (DSRM) and performing an authoritative restore, which is slow and disruptive.

Enabling the Recycle Bin is a one-way, non-disruptive operation. Once enabled, deleted objects can be restored instantly with their SIDs, group memberships, and attributes intact.

Run this on a Domain Controller with sufficient privileges:

```powershell
Enable-ADOptionalFeature -Identity 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target (Get-ADForest).RootDomain -Confirm:$false
```

Since the OUs created by `scripts/Deploy-ADLandingZone.ps1` are also flagged with `ProtectedFromAccidentalDeletion`, enabling the Recycle Bin gives you two independent layers of protection against accidental deletion.
