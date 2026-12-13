# Security

Glowlid runs a helper with Full Disk Access and, if you enable the lid logo, a root script allowed through sudoers
for exactly `glowlid-logo on`, `off` and `status`. Please report a way around either, such as command injection,
a path the helper trusts that another user can write, or a wider sudoers rule, privately through
[GitHub security advisories](https://github.com/Marloxo/glowlid/security/advisories/new) and not in a public issue.

Known and accepted: any process running as you can post the four notifications that flip the touch and logo settings.
