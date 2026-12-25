<!-- BEGIN authorship -->
**Source:** [Linux `man-pages`—`dir_colors(5)`](../licences/linux-man-pages-dir-colors/README.md)
<!-- Copyright 2001 Martin Schulze; Copyright the authors of the Linux man-pages project; licensed under GPL-2.0-or-later. -->
<!-- END authorship -->

<!-- TODO: Verify accuracy, licence terms, and excerpt scope of this attribution against ../licences/linux-man-pages-dir-colors/README.md; see ../licences/README.md#attribution-disclaimer. -->

<!-- BEGIN source: linux-man-pages-dir-colors -->
https://linux.die.net/man/5/dir_colors

ISO 6429 (ANSI) color sequences

0 default color
1 brighter colors
4 underlined text
5 flashing text
30 black foreground
31 red foreground
32 green foreground
33 yellow (or brown) foreground
34 blue foreground
35 purple foreground
36 cyan foreground
37 white (or gray) foreground
40 black background
41 red background
42 green background
43 yellow (or brown) background
44 blue background
45 purple background
46 cyan background
47 white (or gray) background

Not all commands will work on all systems or display devices.

`ls` uses the following defaults:

NORMAL   0       Normal (nonfilename) text
FILE     0       Regular file
DIR      32      Directory
LINK     36      Symbolic link
ORPHAN   undefined       Orphaned symbolic link
MISSING  undefined       Missing file
FIFO     31      Named pipe (FIFO)
SOCK     33      Socket
BLK      44;37   Block device
CHR      44;37   Character device
EXEC     35      Executable file
<!-- END source: linux-man-pages-dir-colors -->
