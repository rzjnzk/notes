<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

Log both `stdout` and `stderr`:

```sh
{
    // ...
} \
    2>&1 | tee "${_path_file_log}" >/dev/null
```

Log only `stderr`:

```sh
{
    // ...
} \
    2>&1 >/dev/null | tee "${_path_file_log}"
```

Log only `stdout`:

```sh
{
    // ...
} \
    >/dev/null 2>&1 | tee "${_path_file_log}"
```
