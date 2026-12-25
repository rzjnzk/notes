<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
<!-- END authorship -->

This script sets up a signal trap to handle SIGINT---the interrupt signal, typically sent when you press Ctrl+C in the terminal---in a custom way.

```sh
_sigint()
{
    # ...

    exit 130
}

# `/bin/bash` will also accept `SIGINT` instead of `INT`, however `/bin/sh -> dash` will not, and throw the error `trap: SIGINT: bad trap`. Use `INT` to be compatible with both.
trap _sigint INT || :
```
