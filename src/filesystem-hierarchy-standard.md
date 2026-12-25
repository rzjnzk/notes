# Filesystem Hierarchy Standard (FHS)

<!-- BEGIN authorship -->
**Source:** [Wikipedia: Filesystem Hierarchy Standard](../licences/wikipedia-fhs/README.md)
<!-- Copyright Contributors to Wikimedia projects; licensed under CC-BY-SA-4.0. -->
<!-- END authorship -->

<!-- TODO: Verify accuracy, licence terms, and excerpt scope of this attribution against ../licences/wikipedia-fhs/README.md; see ../licences/README.md#attribution-disclaimer. -->
<!-- TODO: Verify IP origin of the AI-generated section below and merge or replace as appropriate. -->

<!-- BEGIN source: wikipedia-fhs -->
The Filesystem Hierarchy Standard (FHS) is a reference describing the conventions used for the layout of Unix-like systems. It has been made popular by its use in Linux distributions, but it is used by other Unix-like systems as well. It is maintained by the Linux Foundation. The latest version is 3.0, released on 3 June 2015.

## Directory structure

Some of these directories only exist in a particular system if certain subsystems, such as the X Window System, are installed.

Most of these directories exist in all Unix-like operating systems and are generally used in much the same way; however, the descriptions here are those used specifically for the FHS and are not considered authoritative for platforms other than Linux.

---

`/`
	- Primary hierarchy root and root directory of the entire file system hierarchy.
    - In the FHS, all files and directories appear under the root directory /, even if they are stored on different physical or virtual devices.

`/bin`
	- Essential command binaries that need to be available in single-user mode, including to bring up the system or repair it, for all users (e.g., cat, ls, cp).

`/boot`
	- Boot loader files (e.g., kernels, initrd).

`/dev`
	- Device files. Examples: `/dev/null`, `/dev/disk0`, `/dev/sda1`, `/dev/tty`, and `/dev/random`.

`/etc`
	- Host-specific system-wide configuration files.
    - There has been controversy over the meaning of the name itself. In early versions of the UNIX Implementation Document from Bell Labs, `/etc` is referred to as the etcetera directory, as this directory historically held everything that did not belong elsewhere (however, the FHS restricts `/etc` to static configuration files and may not contain binaries). Since the publication of early documentation, the directory name has been re-explained in various ways. Recent interpretations include backronyms such as "Editable Text Configuration" or "Extended Tool Chest".

`/etc/opt`
	- Configuration files for add-on packages stored in /opt.

`/etc/sgml`
	- Configuration files, such as catalogs, for software that processes SGML.

`/etc/X11`
	- Configuration files for the X Window System, version 11.

`/etc/xml`
	- Configuration files, such as catalogs, for software that processes XML.

`/home`
	- Users' home directories, containing saved files, personal settings, etc.

`/lib`
	- Libraries essential for the binaries in `/bin` and `/sbin`.

`/lib<qual>`
	- Alternate format essential libraries. These are typically used on systems that support more than one executable code format, such as systems supporting 32-bit and 64-bit versions of an instruction set. Such directories are optional, but if they exist, they have some requirements.

`/media`
	- Mount points for removable media such as CD-ROMs.
    - Appeared in FHS-2.3 in 2004.

`/mnt`
	- Temporarily mounted filesystems.

`/opt`
	- Add-on application software packages.
    - Convention dictates that each software suite reside in a self-contained directory, for example: `/opt/google/chrome/`.

`/proc`
	- Virtual filesystem providing process and kernel information as files. In Linux, corresponds to a procfs mount. Generally, automatically generated and populated by the system, on the fly.

`/root`
	- Home directory for the root user.

`/run`
	- Run-time variable data: Information about the running system since last boot, for example, currently logged-in users and running daemons. Files under this directory must be either removed or truncated at the beginning of the boot process, but this is not necessary on systems that provide this directory as a temporary filesystem (`tmpfs`).
    - Appeared in FHS-3.0 in 2015.

`/sbin`
	- Essential system binaries. For example: `fsck`, `init`, `route`, etc.

`/srv`
	- Site-specific data served by this system, such as data and scripts for web servers, data offered by FTP servers, and repositories for version control systems.
    - Appeared in FHS-2.3 in 2004.

`/sys`
	- Contains information about devices, drivers, and some kernel features.

`/tmp`
	- Directory for temporary files (see also `/var/tmp`). Often not preserved between system reboots and may be severely size-restricted.

`/usr*`
    - `/usr` originally stood for "user". This was an artifact of early Unix programming. Specifically, when Ken Thompson and Dennis Ritchie were migrating Unix to a PDP-11, the contents of the `/bin` and `/lib` directories, which were to be the first directories mounted on startup and to contain all essentials for the OS to function, became too large to fit on an RK05 disk drive. So they put some of those files on a second RK05, making sure that the first drive contained everything required for loading the second one. The rest of the files were put into the `/usr` directory. When they got a third drive, users' files were moved to a new directory named /home.

`/usr`
	- Secondary hierarchy for read-only user data; contains the majority of (multi-)user utilities and applications. Should be shareable and read-only.

`/usr/bin`
	- Non-essential command binaries (not needed in single-user mode); for all users.

`/usr/include`
	- Standard include files.

`/usr/lib`
	- Libraries for the binaries in `/usr/bin` and `/usr/sbin.`

`/usr/libexec`
	- Binaries run by other programs that are not intended to be executed directly by users or shell scripts (optional).

`/usr/lib<qual>`
	- Alternative-format libraries (e.g., /usr/lib32 for 32-bit libraries on a 64-bit machine (optional)).

`/usr/local`
	- Tertiary hierarchy for local data, specific to this host. Typically has further subdirectories (e.g., bin, lib, share).
    - Historically and strictly according to the standard, `/usr/local` is for data that must be stored on the local host (as opposed to `/usr`, which may be mounted across a network). Most of the time `/usr/local` is used for installing software/data that are not part of the standard operating system distribution (in such case, `/usr` would only contain software/data that are part of the standard operating system distribution). It is possible that the FHS standard may in the future be changed to reflect this de facto convention.

`/usr/sbin`
	- Non-essential system binaries (e.g., daemons for various network services).

`/usr/share`
	- Architecture-independent (shared) data.

`/usr/src`
	- Source code (e.g., the kernel source code with its header files).

`/usr/X11R6`
	- X Window System, Version 11, Release 6 (up to FHS-2.3, optional).

`/var`
	- Variable files: files whose content is expected to continually change during normal operation of the system, such as logs, spool files, and temporary e-mail files.

`/var/cache`
	- Application cache data. Such data are locally generated as a result of time-consuming I/O or calculation. The application must be able to regenerate or restore the data. The cached files can be deleted without loss of data.

`/var/lib`
	- State information. Persistent data modified by programs as they run (e.g., databases, packaging system metadata, etc.).

`/var/lock`
	- Lock files. Files keeping track of resources currently in use.

`/var/log`
	- Log files. Various logs.

`/var/mail`
	- Mailbox files. In some distributions, these files may be located in the deprecated `/var/spool/mail`.

`/var/opt`
	- Variable data from add-on packages that are stored in `/opt`.

`/var/run`
	- Run-time variable data. This directory contains system information data describing the system since it was booted.

In FHS 3.0, `/var/run` is replaced by `/run`; a system should either continue to provide a `/var/run` directory or provide a symbolic link from `/var/run` to `/run` for backwards compatibility.

`/var/spool`
	- Spool for tasks waiting to be processed (e.g., print queues and outgoing mail queue).

`/var/spool/mail`
	- Deprecated location for users' mailboxes.

`/var/tmp`
	- Temporary files to be preserved between reboots.

---

## FHS compliance

Most Linux distributions follow the Filesystem Hierarchy Standard and declare it their own policy to maintain FHS compliance. GoboLinux and NixOS provide examples of intentionally non-compliant filesystem implementations.

Some distributions generally follow the standard but deviate from it in some areas. The FHS is a "trailing standard", and so documents common practices at a point in time. Of course, times change, and distribution goals and needs call for experimentation. Some common deviations include:

- Modern Linux distributions include a `/sys` directory as a virtual filesystem (`sysfs`, comparable to `/proc`, which is a `procfs`), which stores and allows modification of the devices connected to the system, whereas many traditional Unix-like operating systems use `/sys` as a symbolic link to the kernel source tree.

- Many modern Unix-like systems (such as FreeBSD and OpenBSD) via their ports systems install third-party packages into `/usr/local`, while keeping code considered part of the operating system in `/usr`.

- Some Linux distributions no longer differentiate between `/lib` and `/usr/lib` and have `/lib` symlinked to `/usr/lib`.

- Some Linux distributions no longer differentiate between /bin and `/usr/bin` and between `/sbin` and `/usr/sbin`. They may symlink `/bin` to `/usr/bin` and `/sbin` to `/usr/sbin`. Other distributions choose to consolidate all four, symlinking them to `/usr/bin`.

Modern Linux distributions include a `/run` directory as a temporary filesystem (`tmpfs`), which stores volatile runtime data, following the FHS version 3.0. According to the FHS version 2.3, such data were stored in `/var/run`, but this was a problem in some cases because this directory is not always available at early boot. As a result, these programs have had to resort to trickery, such as using `/dev/.udev`, `/dev/.mdadm`, `/dev/.systemd` or `/dev/.mount` directories, even though the device directory is not intended for such data. Among other advantages, this makes the system easier to use normally with the root filesystem mounted read-only. For example, below are the changes Debian made in its 2013 Wheezy release:

- /dev/.* → /run/*
- /dev/shm → /run/shm
- /dev/shm/* → /run/*
- /etc/* (writeable files) → /run/*
- /lib/init/rw → /run
- /var/lock → /run/lock
- /var/run → /run
- /tmp → /run/tmp

## History

FHS was created as the FSSTND (short for "Filesystem Standard"), largely based on similar standards for other Unix-like operating systems. Notable examples are these: the hier(7) description of file system layout, which has existed since the release of Version 7 Unix (in 1979); the SunOS filesystem(7) and its successor, the Solaris filesystem(7).
<!-- END source: wikipedia-fhs -->

# AI OUTPUT

TODO: Merge information with the above.

# Linux Root Directory and Common Subdirectories: Semantics and Normative Usage

This document provides a comprehensive exposition of the semantic intent and conventional roles of all first-level directories beneath the root (`/`) in standard Linux-based operating systems. It also enumerates and explains the rationale for select subordinate paths widely recognized or adopted in prevailing distributions.

---

## `/` — Root Directory

The apex of the hierarchical filesystem. All absolute pathnames are rooted here. It provides the conceptual and functional anchor point for the entire file namespace.

---

## `/bin`

* Contains essential user-space binaries required for single-user mode and early boot.
* Required for system functionality in the absence of mounted `/usr`.
* Typical contents: `ls`, `mv`, `cp`, `bash`, `cat`, `mkdir`.

## `/boot`

* Hosts static files necessary for the initial bootstrapping of the kernel.
* Includes bootloader configuration and binary payloads.
* Canonical files: `vmlinuz-*`, `initrd.img`, `grub/`

## `/dev`

* A dynamic pseudo-filesystem (typically `devtmpfs`) exposing kernel device nodes.
* Reflects devices as represented by the kernel, abstracted into a unified file interface.
* Examples: block devices (`/dev/sda`), character devices (`/dev/null`, `/dev/random`).

## `/etc`

* Contains host-specific, system-wide configuration files.
* Reserved for static configuration — it must remain writable and human-editable but should not contain binaries or runtime data.
* Examples: `/etc/fstab`, `/etc/passwd`, `/etc/hostname`.

### `/etc/alternatives`

* Managed by the `update-alternatives` system.
* Provides a symbolic link structure to resolve multiple implementations of interchangeable components (e.g., editors, JVMs).

## `/home`

* Top-level directory for user-specific data, preferences, and state.
* Each user account conventionally maps to a subdirectory: `/home/alice`, `/home/bob`.

## `/lib`, `/lib64`

* Hosts essential shared libraries required by binaries in `/bin` and `/sbin`.
* `/lib64` is used on 64-bit architectures for ABI separation.

## `/media`

* Mount point for removable storage devices (e.g., USB, CD-ROM), typically auto-managed by udisks or similar frameworks.
* Example: `/media/user/MyUSB`

## `/mnt`

* Reserved for transient mounting operations by system administrators.
* Lacks automated semantics — left intentionally free-form.

## `/opt`

* Designated for add-on software packages delivered outside of the distribution’s package manager.


## `/proc`

* A mount of `procfs`, exposing kernel and process internals in a file-oriented interface.
* Not a real filesystem: dynamically synthesized at runtime.
* Examples: `/proc/cpuinfo`, `/proc/meminfo`, `/proc/PID/`.

## `/root`

* Home directory for the superuser account.
* Typically resides on the root filesystem to ensure availability during rescue operations.

## `/run`

* Contains volatile runtime information (e.g., PID files, sockets) generated since system startup.
* Supersedes the deprecated `/var/run`.

## `/sbin`

* Contains system administration binaries essential for bootstrapping, recovery, and low-level configuration.
* Examples: `fsck`, `mount`, `iptables`, `reboot`.

## `/srv`

* Provides a standard location for data served by network daemons (e.g., web, FTP).
* Examples: `/srv/http/`, `/srv/ftp/`

## `/sys`

* A mount of `sysfs`, representing kernel objects in a hierarchical structure.
* Serves as the primary user-space interface for runtime hardware configuration.

## `/tmp`

* Temporary storage for short-lived files.
* Typically world-writable with sticky bit protection.
* Subject to periodic or on-reboot cleanup.

## `/usr`

* Secondary hierarchy intended for shareable, read-only data.
* Historically meant for "user system resources" — now functionally central.

### `/usr/bin`

* Contains the majority of non-essential command-line binaries.
* Examples: `vim`, `gcc`, `python3`, `firefox`.

### `/usr/sbin`

* Analogous to `/usr/bin`, but for administrative tools not required for base system boot.

### `/usr/lib`, `/usr/lib64`

* Architecture-specific libraries for binaries in `/usr/bin` and `/usr/sbin`.
* `/usr/lib64` provides ABI separation on 64-bit platforms.

### `/usr/local`

* Reserved for manually compiled or locally installed software not managed by the system package manager.
* Structure mirrors `/usr`: includes `bin/`, `lib/`, `share/`, etc.

### `/usr/share`

* Contains architecture-independent, read-only data.
* Examples: documentation, locale files, icons, man pages.

## `/var`

* Hosts variable data that is expected to change during system operation.

### `/var/log`

* Contains system and application log files.
* Canonical examples: `syslog`, `auth.log`, `dmesg`.

### `/var/tmp`

* Temporary files expected to persist across system reboots.

### `/var/lib`

* Persistent state data managed by applications and system services.
* Examples: `dpkg/`, `systemd/`, `docker/`

### `/var/run` *(deprecated)*

* Historically used for runtime state; now replaced by `/run`.

---

## Less Common or Specialized Directories

### `/lost+found`

* Created by `mkfs` on filesystems using ext-family formats.
* Used by `fsck` to recover orphaned files following corruption or improper shutdown.

### `/selinux`

* Exists only when SELinux is enabled.
* Contains the SELinux virtual filesystem used for policy enforcement and introspection.

---

This reference aligns with the [Filesystem Hierarchy Standard (FHS)](https://refspecs.linuxfoundation.org/FHS_3.0/fhs/index.html) and captures the prevailing consensus across contemporary Linux distributions.
