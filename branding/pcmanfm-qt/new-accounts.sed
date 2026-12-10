# Files in accounts made from now on (/etc/skel): larger icons with more room,
# and a narrower side pane. Applied to /etc/xdg/pcmanfm-qt/lxqt/settings.conf.
s/^BigIconSize=.*/BigIconSize=64/
s/^SplitterPos=.*/SplitterPos=210/
/^\[FolderView\]$/a FolderViewCellMargins=@Size(8 6)
