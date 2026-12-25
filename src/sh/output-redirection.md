<!-- TODO: Verify IP origin and add an authorship/copyright notice or attribution; file notes AI-generated content. -->

TODO: Fact check this file since some information was AI-generated.
TODO: Consider reordering to improve clarity.
TODO: Check for any missing redirection examples.

The following examples comply with the POSIX.1-2017 specification. Notes below specify if commands work in all Bourne shells, including the original UNIX Version 7 Bourne shell, and indicate their portability:

Note on /dev/null Portability: /dev/null became standard in most UNIX systems starting from System III (1980). However, it may not be available on specialized UNIX variants after 1980. This may affect commands that redirect to /dev/null.

`/dev/null` was available before System III. It was introduced in Version 8 of UNIX, which was a research version and not widely distributed. `/dev/null` was also present in BSD UNIX variants. By the time System III was released in 1980, it had already become more widely available. However, very early UNIX versions, such as UNIX Version 7 (1979), did not have `/dev/null`, and its availability in early UNIX systems could vary, especially in specialized or early adaptations.

## Redirect stdout:

```sh
command_here > "${_path_file}"
```

**Portable:** Supported in all Bourne shells, including the original from UNIX Version 7 (1979).

## Redirect stderr:

```sh
command_here 2> "${_path_file}"
```

**Not Portable to UNIX V7 (1979):** Redirecting file descriptor `2` was not supported in UNIX Version 7 Bourne shell. This feature became standard starting from System III (1980).

## Redirect both stdout and stderr:

```sh
command_here > "${_path_file}" 2>&1
```

**Not Portable to UNIX V7 (1979):** Redirecting both stdout and stderr using `2>&1` was not supported in UNIX Version 7. This feature became standard from System III (1980).

## Append stdout:

```sh
command_here >> "${_path_file}"
```

**Portable:** Supported in all Bourne shells, including the original from UNIX Version 7 (1979).

## Append stderr:

```sh
command_here 2>> "${_path_file}"
```

**Not Portable to UNIX V7 (1979):** Redirecting stderr (`2>>`) was not available in UNIX Version 7. This became standard in System III (1980).

## Append both stdout and stderr:

```sh
command_here >> "${_path_file}" 2>&1
```

**Not Portable to UNIX V7 (1979):** Redirecting both stdout and stderr was not supported in UNIX Version 7. Became standard in System III (1980).

## Redirect stdin from a file:

```sh
command_here < "${_path_file}"
```

**Portable:** Supported in all Bourne shells, including the original from UNIX Version 7 (1979).

## Redirect stdout and stderr to different files:

```sh
command_here > "${_path_file_stdout}" 2> "${_path_file_stderr}"
```

**Not Portable to UNIX V7 (1979):** Redirecting stderr (`2>`) was not available in UNIX Version 7. Became standard from System III (1980).

