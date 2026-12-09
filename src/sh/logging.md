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
