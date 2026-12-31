# 04 - File shares, NTFS permissions and Access-Based Enumeration

**Goal:** department shares where access is decided by group membership, proved with real user logins.
**Script:** [`04-file-shares-and-ntfs.ps1`](../scripts/04-file-shares-and-ntfs.ps1).

## Two layers
1. **Share permissions** (who can connect): kept broad - Full for Domain Admins, Change for Authenticated Users.
2. **NTFS permissions** (what they can do): the real rules, set with `icacls` after removing inheritance.

| Folder | Rule |
|---|---|
| Finance / Operations / IT / Management | `GG-<dept>` Modify; Domain Admins and SYSTEM Full |
| Finance and Operations | plus `GG-Management` Read and Execute |
| Public | Domain Users Modify |

The stricter layer wins. Access-Based Enumeration is on for the four department shares so folders a user cannot open are hidden from them.

![Shares](img/g04-shares.png)
![NTFS permissions on Finance](img/g04-ntfs.png)
![ABE](img/g04-abe.png)

## Test matrix (all passed)
| User | Share | Expected | Result |
|---|---|---|---|
| Esther (Finance) | Finance | read and write | listed, wrote a file |
| Esther (Finance) | IT | denied | Access denied |
| Amina (IT) | Finance | denied | Access denied |
| Grace (Management) | Finance | read only | listed, write denied |

![Esther denied on IT](img/g04-esther-denied-it.png)
![Grace write denied](img/g04-grace-write-denied.png)

## Lessons
- **My first test was invalid.** `net use` failed with errors 86 and 1326, so the commands after it ran as the domain administrator, who can open everything. I only trust a test when the login itself succeeded; the repeated test stops if `net use` does not report success.
- The 9-character password was refused by the new 10-character policy.
- The same checks were repeated later from the Windows 11 client ([05](05-windows-11-client-join.md)); I observed them but did not capture those screens.

## Limits
No quotas or file screening (FSRM), no auditing, no shadow copies or DFS, no home folders.
