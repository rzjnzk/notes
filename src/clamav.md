<!-- BEGIN authorship -->
**Author:** [Robert Zack Jaidyn Norris-Karr](https://github.com/rzjnzk)
<!-- Copyright (c) 2026 Robert Zack Jaidyn Norris-Karr -->
**Source:** [HowtoForge—ClamAV on Ubuntu](../licences/howtoforge-clamav-ubuntu/README.md)
<!-- Copyright belongs to the original author and HowtoForge; quoted passage delimited below. -->
<!-- END authorship -->

<!-- TODO: Verify accuracy, licence terms, and excerpt scope of this attribution against ../licences/howtoforge-clamav-ubuntu/README.md, or paraphrase in original words; see ../licences/README.md#attribution-disclaimer. -->

See: <https://www.howtoforge.com/tutorial/clamav-ubuntu/>

`sudo freshclam`
    - Running this will check for updates clamav updates.
    - It may be a good idea to add a `cron` job for this command.


<!-- BEGIN source: howtoforge-clamav-ubuntu -->
> Now we are ready to scan our system. To do this, you can use the “clamscan” command. This is a rich command that can work with many different parameters so you'd better insert “clamscan –-help” on the terminal first and see the various things that what you can do with it.
<!-- END source: howtoforge-clamav-ubuntu -->
    - Consider command flags, then procees to add `cron` job[s] for this command, and alter any other configuraation files.

`clamscan -r --bell -i "${HOME}/Downloads"`

> `clamscan -r /`
Will output infected files after a full scan of the system.
