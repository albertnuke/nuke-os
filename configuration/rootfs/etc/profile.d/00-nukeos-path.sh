# Nuke OS: one PATH for everyone. System tools such as ip, sysctl and modinfo
# live in /usr/sbin; leaving it out of normal users' PATH only hides them
# (permissions, not PATH, decide what a user may do).
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
export PATH
