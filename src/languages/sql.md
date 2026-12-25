# SQL

<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

## Change the password for an existing user.

```sql
ALTER USER 'USERNAME_HERE'@'HOSTNAME_HERE' IDENTIFIED BY 'PASSWORD_HERE';
```

For example:

```sql
ALTER USER 'root'@'localhost' IDENTIFIED BY 'admin';
```

## Reload MySQL's user privilege data into memory.

```sql
FLUSH PRIVILEGES;
```
